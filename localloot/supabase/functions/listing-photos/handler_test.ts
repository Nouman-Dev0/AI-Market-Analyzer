// Run with: deno test (in this folder). Needs no Supabase project.
import { deepStrictEqual as equal, ok } from "node:assert/strict";
import { createLocalJWKSet, exportJWK, generateKeyPair, SignJWT } from "jose";
import { type Bucket, createHandler, MAX_BYTES, MAX_LISTINGS, MAX_PER_LISTING } from "./handler.ts";
import { cleanPhoto } from "./photo.ts";

const PROJECT = "test-project";
const { privateKey, publicKey } = await generateKeyPair("RS256");
const stranger = await generateKeyPair("RS256");
const keys = createLocalJWKSet({ keys: [{ ...await exportJWK(publicKey), kid: "k", alg: "RS256" }] });

function token(claims: Record<string, unknown> = {}, key = privateKey) {
  const now = Math.floor(Date.now() / 1000);
  return new SignJWT({
    sub: "seller", email_verified: true, aud: PROJECT, iat: now, exp: now + 3600,
    iss: `https://securetoken.google.com/${PROJECT}`, ...claims,
  }).setProtectedHeader({ alg: "RS256", kid: "k" }).sign(key);
}

function fakeBucket(files: string[] = []) {
  const stored = new Map<string, Uint8Array>(files.map((f) => [f, new Uint8Array()]));
  const bucket: Bucket = {
    count: (folder, limit) => {
      const inside = [...stored.keys()].filter((f) => f.startsWith(`${folder}/`))
        .map((f) => f.slice(folder.length + 1).split("/")[0]);
      return Promise.resolve(Math.min(new Set(inside).size, limit));
    },
    upload: (path, bytes) => Promise.resolve(void stored.set(path, bytes)),
    remove: (paths) => Promise.resolve(paths.filter((p) => stored.delete(p)).length),
    publicUrl: (path) => `https://cdn.test/${path}`,
  };
  return { stored, handle: createHandler(PROJECT, keys, bucket) };
}

const bytesOf = (text: string) => [...new TextEncoder().encode(text)];
const segment = (marker: number, data: number[]) =>
  [0xff, marker, (data.length + 2) >> 8, (data.length + 2) & 255, ...data];
const SCAN = [0xff, 0xda, 0, 2, 1, 2, 3, 0xff, 0xd9];
const JPEG = new Uint8Array([0xff, 0xd8, ...segment(0xdb, [1, 2]), ...SCAN]);

function post(auth: string | null, body: Uint8Array<ArrayBuffer> = JPEG, listingId = "listing1") {
  return new Request(`https://x.test/listing-photos?listingId=${encodeURIComponent(listingId)}`, {
    method: "POST", body, headers: auth ? { authorization: `Bearer ${auth}` } : {},
  });
}
const del = (auth: string, paths: unknown) =>
  new Request("https://x.test/listing-photos", {
    method: "DELETE", body: JSON.stringify({ paths }), headers: { authorization: `Bearer ${auth}` },
  });
async function refused(response: Response, status: number, reason: string) {
  equal([response.status, await response.json()], [status, { reason }]);
}

Deno.test("stores a photo in the seller's own folder", async () => {
  const { stored, handle } = fakeBucket();
  const response = await handle(post(await token()));
  equal(response.status, 200);
  const [path] = stored.keys();
  ok(/^seller\/listing1\/\d{13}_[0-9a-f]{8}\.jpg$/.test(path), path);
  equal(await response.json(), { url: `https://cdn.test/${path}` });
});

Deno.test("refuses every login that is not a valid one for this app", async () => {
  const { stored, handle } = fakeBucket();
  const past = Math.floor(Date.now() / 1000) - 7200;
  const b64 = (v: unknown) => btoa(JSON.stringify(v)).replace(/=+$/, "");
  const bad: Record<string, string | null> = {
    none: null,
    nonsense: "abc",
    unsigned: `${b64({ alg: "none" })}.${b64({ sub: "seller", aud: PROJECT })}.`,
    "signed by someone else": await token({}, stranger.privateKey),
    expired: await token({ iat: past, exp: past + 3600 }),
    "another app": await token({ aud: "other" }),
    "another issuer": await token({ iss: "https://securetoken.google.com/other" }),
    "no user": await token({ sub: "" }),
    "a path as user": await token({ sub: "../victim" }),
  };
  for (const [what, auth] of Object.entries(bad)) {
    const response = await handle(post(auth));
    equal([what, response.status], [what, 401]);
    await response.body?.cancel();
  }
  await refused(await handle(post(await token({ email_verified: false }))), 403, "email-not-verified");
  equal(stored.size, 0);
});

Deno.test("refuses bad photos and listing ids", async () => {
  const { stored, handle } = fakeBucket();
  const auth = await token();
  await refused(await handle(post(auth, new TextEncoder().encode("<html>"))), 415, "not-a-photo");
  await refused(await handle(post(auth, new Uint8Array())), 415, "not-a-photo");
  await refused(await handle(post(auth, new Uint8Array(MAX_BYTES + 1))), 413, "too-large");
  for (const id of ["", "../other", "a/b"]) {
    await refused(await handle(post(auth, JPEG, id)), 400, "bad-request");
  }
  equal(stored.size, 0);
});

Deno.test("limits photos for one listing and listings for one person", async () => {
  const auth = await token();
  const full = fakeBucket(Array.from({ length: MAX_PER_LISTING }, (_, i) => `seller/listing1/${i}.jpg`));
  await refused(await full.handle(post(auth)), 409, "too-many-photos");

  const many = fakeBucket(Array.from({ length: MAX_LISTINGS }, (_, i) => `seller/l${i}/1.jpg`));
  await refused(await many.handle(post(auth)), 409, "too-many-listings");
  equal((await many.handle(post(auth, JPEG, "l3"))).status, 200, "adding to an existing listing");
});

Deno.test("deletes only the seller's own photos", async () => {
  const { stored, handle } = fakeBucket(["seller/l/1.jpg", "victim/l/1.jpg"]);
  const auth = await token();
  await refused(await handle(del(auth, ["victim/l/1.jpg"])), 403, "not-yours");
  await refused(await handle(del(auth, ["seller/l/1.jpg", "victim/l/1.jpg"])), 403, "not-yours");
  for (const paths of [null, [], [5], ["seller"], ["seller/../victim/l/1.jpg"], ["seller/../1.jpg"]]) {
    await refused(await handle(del(auth, paths)), 400, "bad-request");
  }
  equal(stored.size, 2);
  equal(await (await handle(del(auth, ["seller/l/1.jpg"]))).json(), { deleted: 1 });
  equal([...stored.keys()], ["victim/l/1.jpg"]);
});

Deno.test("removes the location from a JPEG but keeps it upright", () => {
  // Little-endian EXIF: orientation 6, then a made-up secret.
  // deno-fmt-ignore
  const exif = [...bytesOf("Exif"), 0, 0, 0x49, 0x49, 42, 0, 8, 0, 0, 0,
    1, 0, 0x12, 0x01, 3, 0, 1, 0, 0, 0, 6, 0, 0, 0, 0, 0, 0, 0, ...bytesOf("GPS-SECRET")];
  const photo = new Uint8Array([
    0xff, 0xd8, ...segment(0xe1, exif), ...segment(0xfe, bytesOf("GPS-SECRET")),
    ...segment(0xdb, [1, 2]), ...SCAN, ...bytesOf("GPS-SECRET"),
  ]);
  const clean = cleanPhoto(photo)!;
  equal(clean.type, "image/jpeg");
  ok(!new TextDecoder("latin1").decode(clean.bytes).includes("GPS-SECRET"));
  // deno-fmt-ignore
  equal([...clean.bytes], [0xff, 0xd8, 0xff, 0xe1, 0, 34, ...bytesOf("Exif"), 0, 0,
    0x4d, 0x4d, 0, 42, 0, 0, 0, 8, 0, 1, 1, 0x12, 0, 3, 0, 0, 0, 1, 0, 6, 0, 0, 0, 0, 0, 0,
    ...segment(0xdb, [1, 2]), ...SCAN]);
  equal(cleanPhoto(clean.bytes)!.bytes, clean.bytes, "cleaning twice changes nothing");
});

Deno.test("removes text from a PNG and refuses a cut-off photo", () => {
  const chunk = (type: string, data: number[]) => [0, 0, 0, data.length, ...bytesOf(type), ...data, 0, 0, 0, 0];
  const start = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, ...chunk("IHDR", [1])];
  const photo = new Uint8Array([...start, ...chunk("eXIf", [9]), ...chunk("tEXt", [9]), ...chunk("IEND", [])]);
  equal([...cleanPhoto(photo)!.bytes], [...start, ...chunk("IEND", [])]);
  equal(cleanPhoto(photo.subarray(0, photo.length - 2)), null);
  equal(cleanPhoto(JPEG.subarray(0, JPEG.length - 2)), null);
});
