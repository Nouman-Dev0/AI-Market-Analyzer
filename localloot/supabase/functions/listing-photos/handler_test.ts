// Run with: deno test (in this folder). Needs no Supabase project.
import { deepStrictEqual as equal, ok } from "node:assert/strict"; // Imports deepStrictEqual as equal, ok from strict
import { createLocalJWKSet, exportJWK, generateKeyPair, SignJWT } from "jose"; // Imports createLocalJWKSet, exportJWK, generateKeyPair, SignJWT from jose
import { type Bucket, createHandler, MAX_BYTES, MAX_LISTINGS, MAX_PER_LISTING } from "./handler.ts"; // Imports Bucket, createHandler, MAX_BYTES, MAX_LISTINGS, MAX_PER_LISTING from handler.ts
import { cleanPhoto } from "./photo.ts"; // Imports cleanPhoto from photo.ts

const PROJECT = "test-project"; // A made-up project
const { privateKey, publicKey } = await generateKeyPair("RS256"); // Makes keys only for the tests
const stranger = await generateKeyPair("RS256"); // Keys of somebody else
const keys = createLocalJWKSet({ keys: [{ ...await exportJWK(publicKey), kid: "k", alg: "RS256" }] }); // The public key used to check logins

function token(claims: Record<string, unknown> = {}, key = privateKey) { // Makes a test login
  const now = Math.floor(Date.now() / 1000); // The current time in seconds
  return new SignJWT({ // Builds the login
    sub: "seller", email_verified: true, aud: PROJECT, iat: now, exp: now + 3600, // A verified seller, valid for an hour
    iss: `https://securetoken.google.com/${PROJECT}`, ...claims, // Comes from Firebase; can be changed
  }).setProtectedHeader({ alg: "RS256", kid: "k" }).sign(key); // Signs it with the given key
}

function fakeBucket(files: string[] = []) { // Makes a fake photo storage
  const stored = new Map<string, Uint8Array>(files.map((f) => [f, new Uint8Array()])); // The files in it
  const bucket: Bucket = { // The storage with its functions
    count: (folder, limit) => { // Fake version of: count
      const inside = [...stored.keys()].filter((f) => f.startsWith(`${folder}/`)) // The files in this folder
        .map((f) => f.slice(folder.length + 1).split("/")[0]); // The first part of each name
      return Promise.resolve(Math.min(new Set(inside).size, limit)); // Counts different names, up to the limit
    },
    upload: (path, bytes) => Promise.resolve(void stored.set(path, bytes)), // Fake version of: upload
    remove: (paths) => Promise.resolve(paths.filter((p) => stored.delete(p)).length), // Fake version of: remove
    publicUrl: (path) => `https://cdn.test/${path}`, // Fake version of: public URL
  };
  return { stored, handle: createHandler(PROJECT, keys, bucket) }; // Returns the files and the function
}

const bytesOf = (text: string) => [...new TextEncoder().encode(text)]; // Turns text into bytes
const segment = (marker: number, data: number[]) => // Builds one block of a JPEG
  [0xff, marker, (data.length + 2) >> 8, (data.length + 2) & 255, ...data]; // The start, the size and the data
const SCAN = [0xff, 0xda, 0, 2, 1, 2, 3, 0xff, 0xd9]; // A tiny picture part of a JPEG
const JPEG = new Uint8Array([0xff, 0xd8, ...segment(0xdb, [1, 2]), ...SCAN]); // A tiny JPEG photo

function post(auth: string | null, body: Uint8Array<ArrayBuffer> = JPEG, listingId = "listing1") { // Makes an upload request
  return new Request(`https://x.test/listing-photos?listingId=${encodeURIComponent(listingId)}`, { // The address with the id of the listing
    method: "POST", body, headers: auth ? { authorization: `Bearer ${auth}` } : {}, // The photo and the login
  });
}
const del = (auth: string, paths: unknown) => // Makes a request to delete photos
  new Request("https://x.test/listing-photos", { // The address of the function
    method: "DELETE", body: JSON.stringify({ paths }), headers: { authorization: `Bearer ${auth}` }, // The files and the login
  });
async function refused(response: Response, status: number, reason: string) { // Checks that a request was refused
  equal([response.status, await response.json()], [status, { reason }]); // Checks that the result is as expected
}

Deno.test("stores a photo in the seller's own folder", async () => { // Test: stores a photo in the seller's own folder
  const { stored, handle } = fakeBucket(); // An empty fake storage
  const response = await handle(post(await token())); // Uploads a photo
  equal(response.status, 200); // Checks that the result is as expected
  const [path] = stored.keys(); // The path of the saved photo
  ok(/^seller\/listing1\/\d{13}_[0-9a-f]{8}\.jpg$/.test(path), path); // Checks that this is true
  equal(await response.json(), { url: `https://cdn.test/${path}` }); // Checks that the result is as expected
});

Deno.test("refuses every login that is not a valid one for this app", async () => { // Test: refuses every login that is not a valid one for this app
  const { stored, handle } = fakeBucket(); // An empty fake storage
  const past = Math.floor(Date.now() / 1000) - 7200; // Two hours ago
  const b64 = (v: unknown) => btoa(JSON.stringify(v)).replace(/=+$/, ""); // Writes data the way logins are written
  const bad: Record<string, string | null> = { // Logins that must not work
    none: null, // Example to test: nothing
    nonsense: "abc", // Example to test: not a login
    unsigned: `${b64({ alg: "none" })}.${b64({ sub: "seller", aud: PROJECT })}.`, // Without a signature
    "signed by someone else": await token({}, stranger.privateKey), // Signed with the wrong key
    expired: await token({ iat: past, exp: past + 3600 }), // Too old
    "another app": await token({ aud: "other" }), // Made for another app
    "another issuer": await token({ iss: "https://securetoken.google.com/other" }), // Made by somebody else
    "no user": await token({ sub: "" }), // Without a person
    "a path as user": await token({ sub: "../victim" }), // With a dangerous id
  };
  for (const [what, auth] of Object.entries(bad)) { // Tries every bad login
    const response = await handle(post(auth)); // Uploads with this login
    equal([what, response.status], [what, 401]); // Checks that the result is as expected
    await response.body?.cancel(); // Throws the answer away
  }
  await refused(await handle(post(await token({ email_verified: false }))), 403, "email-not-verified"); // Must be refused: email not verified
  equal(stored.size, 0); // Checks that the result is as expected
});

Deno.test("refuses bad photos and listing ids", async () => { // Test: refuses bad photos and listing ids
  const { stored, handle } = fakeBucket(); // An empty fake storage
  const auth = await token(); // A good login
  await refused(await handle(post(auth, new TextEncoder().encode("<html>"))), 415, "not-a-photo"); // Must be refused: not a photo
  await refused(await handle(post(auth, new Uint8Array())), 415, "not-a-photo"); // Must be refused: not a photo
  await refused(await handle(post(auth, new Uint8Array(MAX_BYTES + 1))), 413, "too-large"); // Must be refused: too large
  for (const id of ["", "../other", "a/b"]) { // Tries bad listing ids
    await refused(await handle(post(auth, JPEG, id)), 400, "bad-request"); // Must be refused: bad request
  }
  equal(stored.size, 0); // Checks that the result is as expected
});

Deno.test("limits photos for one listing and listings for one person", async () => { // Test: limits photos for one listing and listings for one person
  const auth = await token(); // A good login
  const full = fakeBucket(Array.from({ length: MAX_PER_LISTING }, (_, i) => `seller/listing1/${i}.jpg`)); // A listing that is full of photos
  await refused(await full.handle(post(auth)), 409, "too-many-photos"); // Must be refused: too many photos

  const many = fakeBucket(Array.from({ length: MAX_LISTINGS }, (_, i) => `seller/l${i}/1.jpg`)); // A person with too many listings
  await refused(await many.handle(post(auth)), 409, "too-many-listings"); // Must be refused: too many listings
  equal((await many.handle(post(auth, JPEG, "l3"))).status, 200, "adding to an existing listing"); // Checks that the result is as expected
});

Deno.test("deletes only the seller's own photos", async () => { // Test: deletes only the seller's own photos
  const { stored, handle } = fakeBucket(["seller/l/1.jpg", "victim/l/1.jpg"]); // Photos of two different people
  const auth = await token(); // A good login
  await refused(await handle(del(auth, ["victim/l/1.jpg"])), 403, "not-yours"); // Must be refused: not yours
  await refused(await handle(del(auth, ["seller/l/1.jpg", "victim/l/1.jpg"])), 403, "not-yours"); // Must be refused: not yours
  for (const paths of [null, [], [5], ["seller"], ["seller/../victim/l/1.jpg"], ["seller/../1.jpg"]]) { // Tries bad lists of files
    await refused(await handle(del(auth, paths)), 400, "bad-request"); // Must be refused: bad request
  }
  equal(stored.size, 2); // Checks that the result is as expected
  equal(await (await handle(del(auth, ["seller/l/1.jpg"]))).json(), { deleted: 1 }); // Checks that the result is as expected
  equal([...stored.keys()], ["victim/l/1.jpg"]); // Checks that the result is as expected
});

Deno.test("removes the location from a JPEG but keeps it upright", () => { // Test: removes the location from a JPEG but keeps it upright
  // Little-endian EXIF: orientation 6, then a made-up secret.
  // deno-fmt-ignore
  const exif = [...bytesOf("Exif"), 0, 0, 0x49, 0x49, 42, 0, 8, 0, 0, 0, // Hidden camera data
    1, 0, 0x12, 0x01, 3, 0, 1, 0, 0, 0, 6, 0, 0, 0, 0, 0, 0, 0, ...bytesOf("GPS-SECRET")]; // with the rotation and a secret text
  const photo = new Uint8Array([ // Builds a photo
    0xff, 0xd8, ...segment(0xe1, exif), ...segment(0xfe, bytesOf("GPS-SECRET")), // with hidden data at the start
    ...segment(0xdb, [1, 2]), ...SCAN, ...bytesOf("GPS-SECRET"), // and after the end
  ]);
  const clean = cleanPhoto(photo)!; // Cleans the photo
  equal(clean.type, "image/jpeg"); // Checks that the result is as expected
  ok(!new TextDecoder("latin1").decode(clean.bytes).includes("GPS-SECRET")); // Checks that this is true
  // deno-fmt-ignore
  equal([...clean.bytes], [0xff, 0xd8, 0xff, 0xe1, 0, 34, ...bytesOf("Exif"), 0, 0, // Checks that the result is as expected
    0x4d, 0x4d, 0, 42, 0, 0, 0, 8, 0, 1, 1, 0x12, 0, 3, 0, 0, 0, 1, 0, 6, 0, 0, 0, 0, 0, 0, // The rotation, written in the other byte order
    ...segment(0xdb, [1, 2]), ...SCAN]); // The rest of the photo
  equal(cleanPhoto(clean.bytes)!.bytes, clean.bytes, "cleaning twice changes nothing"); // Checks that the result is as expected
});

Deno.test("removes text from a PNG and refuses a cut-off photo", () => { // Test: removes text from a PNG and refuses a cut-off photo
  const chunk = (type: string, data: number[]) => [0, 0, 0, data.length, ...bytesOf(type), ...data, 0, 0, 0, 0]; // Builds one block of a PNG
  const start = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, ...chunk("IHDR", [1])]; // The start of a PNG
  const photo = new Uint8Array([...start, ...chunk("eXIf", [9]), ...chunk("tEXt", [9]), ...chunk("IEND", [])]); // A PNG with two hidden blocks
  equal([...cleanPhoto(photo)!.bytes], [...start, ...chunk("IEND", [])]); // Checks that the result is as expected
  equal(cleanPhoto(photo.subarray(0, photo.length - 2)), null); // Checks that the result is as expected
  equal(cleanPhoto(JPEG.subarray(0, JPEG.length - 2)), null); // Checks that the result is as expected
});
