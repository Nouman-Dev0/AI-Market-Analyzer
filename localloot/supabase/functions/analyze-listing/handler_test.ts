// Run with: deno test --no-lock (in this folder). Never calls the real Gemini.
import { deepStrictEqual as equal, ok, rejects } from "node:assert/strict";
import { createLocalJWKSet, exportJWK, generateKeyPair, SignJWT } from "jose";
import { loadListing } from "../_shared/firestore.ts";
import { createHandler, type Deps } from "./handler.ts";
import { LISTING_FIELD_MASK, redactPersonal } from "./listing.ts";
import { photoPath } from "./photos.ts";

const PROJECT = "test-project";
const { privateKey, publicKey } = await generateKeyPair("RS256");
const keys = createLocalJWKSet({ keys: [{ ...await exportJWK(publicKey), kid: "k", alg: "RS256" }] });

function token(claims: Record<string, unknown> = {}) {
  const now = Math.floor(Date.now() / 1000);
  return new SignJWT({
    sub: "buyer1", email_verified: true, aud: PROJECT, iat: now, exp: now + 3600,
    iss: `https://securetoken.google.com/${PROJECT}`, ...claims,
  }).setProtectedHeader({ alg: "RS256", kid: "k" }).sign(privateKey);
}

const ID = "AbCdEf0123456789wxyz";
const PUBLIC = "https://abc.supabase.co/storage/v1/object/public/listing-photos";
const LISTING = {
  sellerId: "seller1", sellerName: "Ayesha Khan", sellerCity: "Lahore", sellerPhone: "03001234567",
  brand: "Samsung", model: "Galaxy S21", storage: "128 GB", ptaStatus: "PTA approved",
  ageRange: "1 to 2 years", askingPrice: 87654, condition: "Good", knownDefects: "None",
  description: "Screen replaced once. Call Ayesha Khan on 0300-1234567 or ayesha@example.com, " +
    "https://evil.example/x IMEI 356938035643809. Final Rs. 85,000.",
  photoUrls: [] as string[], batteryHealth: 91, accessories: ["Box", "Charger"], status: "active",
};
const OUTPUT = {
  possibleMismatches: ["Known defects says none, but the description mentions a replaced screen."],
  unverifiedClaims: ["Battery health of 91 percent is the seller's claim."],
  suggestedChecks: ["Check the touch response across the whole screen."],
};
const SEEN = { ...OUTPUT, photosShowPhone: true, visibleObservations: ["The back glass shows a scratch."] };

function reply(output: unknown, finishReason = "STOP"): Response {
  const text = typeof output === "string" ? output : JSON.stringify(output);
  return Response.json({ candidates: [{ finishReason, content: { parts: [{ text }] } }] });
}

function setup(listing: object | undefined = LISTING, answer: () => Response | Promise<Response> = () => reply(OUTPUT), deps: Partial<Deps> = {}) {
  const seen = { uses: 0, calls: [] as { url: string; body: string }[], paths: [] as string[] };
  const handle = createHandler({
    projectId: PROJECT,
    keys,
    loadListing: () => Promise.resolve(listing as Record<string, unknown> | undefined),
    takeUse: () => Promise.resolve((seen.uses++, "ok")),
    returnUse: () => Promise.resolve(void seen.uses--),
    download: (path) => {
      seen.paths.push(path);
      return Promise.resolve(new Uint8Array([1, 2, 3]));
    },
    geminiKey: () => "test-key",
    fetch: (url, init) => {
      seen.calls.push({ url: String(url), body: String(init?.body) });
      return Promise.resolve().then(answer);
    },
    ...deps,
  });
  return { seen, handle };
}

async function post(body: unknown = { listingId: ID }, auth?: string | null) {
  const login = auth === undefined ? await token() : auth;
  return new Request("https://x.test/analyze-listing", {
    method: "POST", body: JSON.stringify(body), headers: login ? { authorization: `Bearer ${login}` } : {},
  });
}
async function refused(response: Response, status: number, reason: string) {
  equal([response.status, await response.json()], [status, { reason }]);
}

Deno.test("refuses people who are not logged in or verified, before loading anything", async () => {
  const { seen, handle } = setup(LISTING, undefined, {
    loadListing: () => { throw new Error("listing was loaded"); },
  });
  await refused(await handle(await post(undefined, null)), 401, "signed-out");
  await refused(await handle(await post(undefined, "abc")), 401, "signed-out");
  await refused(await handle(await post(undefined, await token({ aud: "other" }))), 401, "signed-out");
  await refused(await handle(await post(undefined, await token({ email_verified: false }))), 403, "email-not-verified");
  for (const body of [null, "abc", [ID], {}, { listingId: 5 }, { listingId: "a/b" }, { listingId: ".." },
    { listingId: "__all__" }, { listingId: "a".repeat(65) }, { listingId: ID, photoUrls: [] }]) {
    await refused(await handle(await post(body)), 400, "invalid-listing-id");
  }
  equal([seen.uses, seen.calls.length], [0, 0]);
});

Deno.test("missing and sold listings use nothing", async () => {
  const missing = setup(undefined, undefined, { loadListing: () => Promise.resolve(undefined) });
  await refused(await missing.handle(await post()), 404, "listing-not-found");
  const sold = setup({ ...LISTING, status: "sold" });
  await refused(await sold.handle(await post()), 409, "listing-not-active");
  equal([missing.seen.uses, sold.seen.uses, sold.seen.calls.length], [0, 0, 0]);
});

Deno.test("stops at the daily limits", async () => {
  for (const [limit, status, reason] of [["user-limit", 429, "daily-limit"], ["total-limit", 503, "ai-unavailable"]] as const) {
    const { seen, handle } = setup(LISTING, undefined, { takeUse: () => Promise.resolve(limit) });
    await refused(await handle(await post()), status, reason);
    equal(seen.calls.length, 0);
  }
});

Deno.test("sends only allowed fields, and only to Gemini", async () => {
  const { seen, handle } = setup();
  const response = await handle(await post());
  equal(await response.json(), {
    listingId: ID, imageStatus: "unavailable", imagesAnalyzed: 0, photosShowPhone: false,
    visibleObservations: [], ...OUTPUT,
  });
  equal([seen.calls.length, seen.uses], [1, 1]);
  const [{ url, body }] = seen.calls;
  equal(new URL(url).host, "generativelanguage.googleapis.com");
  for (const secret of ["Ayesha", "Khan", "1234567", "example.com", "evil.example", "356938035643809",
    "Lahore", "seller1", "87654", "85,000", "buyer1", "test-key"]) {
    ok(!(url + body).includes(secret), `${secret} was sent`);
  }
  for (const wanted of ["Samsung", "Galaxy S21", "128 GB", "Screen replaced once", "91", "Charger"]) {
    ok(body.includes(wanted), `${wanted} was not sent`);
  }
});

Deno.test("sends the listing's own photos in order and opens no other address", async () => {
  const photoUrls = [`${PUBLIC}/seller1/${ID}/2.jpg`, `${PUBLIC}/seller1/${ID}/1.png`];
  const all = setup({ ...LISTING, photoUrls }, () => reply(SEEN));
  const result = await (await all.handle(await post())).json();
  equal([result.imageStatus, result.imagesAnalyzed, result.photosShowPhone], ["analyzed", 2, true]);
  equal(all.seen.paths, [`seller1/${ID}/2.jpg`, `seller1/${ID}/1.png`]);
  const images = JSON.parse(all.seen.calls[0].body).contents[0].parts.slice(1);
  equal(images, ["image/jpeg", "image/png"].map((mimeType) => ({ inlineData: { mimeType, data: "AQID" } })));

  const some = setup({ ...LISTING, photoUrls: [...photoUrls, "http://169.254.169.254/x.jpg"] }, () => reply(SEEN));
  equal((await (await some.handle(await post())).json()).imageStatus, "partial");
  equal(some.seen.paths.length, 2);

  for (const url of [5, "", `${PUBLIC}/victim/${ID}/1.jpg`, `${PUBLIC}/seller1/../victim/1.jpg`,
    `${PUBLIC}/seller1/${ID}/1.jpg?x`, `https://evil.example/?${PUBLIC}/seller1/${ID}/1.jpg`,
    `https://evil.example/storage/v1/object/public/listing-photos/seller1/${ID}/1.jpg`]) {
    equal(photoPath(url, "seller1"), null, String(url));
  }
});

Deno.test("a storage failure is not blamed on the seller and uses nothing", async () => {
  const photoUrls = [`${PUBLIC}/seller1/${ID}/1.jpg`];
  const { seen, handle } = setup({ ...LISTING, photoUrls }, undefined, {
    download: () => Promise.reject(new Error("down")),
  });
  await refused(await handle(await post()), 500, "server-error");
  equal([seen.uses, seen.calls.length], [0, 0]);
});

Deno.test("tries again after a lost connection or an overloaded Gemini", async () => {
  let calls = 0;
  const { seen, handle } = setup(LISTING, () => {
    calls++;
    if (calls === 1) throw new TypeError("connection lost");
    return calls === 2 ? new Response("busy", { status: 503 }) : reply(OUTPUT);
  });
  equal((await handle(await post())).status, 200);
  equal([calls, seen.uses], [3, 1]);
});

Deno.test("gives the use back when Gemini could not be reached", async () => {
  for (const [status, calls] of [[400, 1], [403, 1], [429, 1], [503, 3]]) {
    const { seen, handle } = setup(LISTING, () => new Response("key=test-key", { status }));
    await refused(await handle(await post()), 503, "ai-unavailable");
    equal([seen.calls.length, seen.uses], [calls, 0], String(status));
  }
});

Deno.test("a timeout stops the request and still counts", async () => {
  const { seen, handle } = setup(LISTING, undefined, {
    timeoutMs: 20,
    fetch: (_url, init) => new Promise((_, reject) =>
      init!.signal!.addEventListener("abort", () => reject(init!.signal!.reason))),
  });
  await refused(await handle(await post()), 504, "ai-timeout");
  equal(seen.uses, 1);
});

Deno.test("refuses bad Gemini answers instead of passing them on", async () => {
  const bad: Record<string, () => Response> = {
    "envelope is not JSON": () => new Response("oops"),
    blocked: () => Response.json({ promptFeedback: { blockReason: "SAFETY" } }),
    "cut off": () => reply(OUTPUT, "MAX_TOKENS"),
    "output is not JSON": () => reply("Looks fine to me"),
    "missing list": () => reply({ ...OUTPUT, suggestedChecks: undefined }),
    "too many items": () => reply({ ...OUTPUT, suggestedChecks: Array(9).fill("Check it.") }),
    "everything empty": () => reply({ possibleMismatches: [], unverifiedClaims: [], suggestedChecks: [] }),
    "extra field": () => reply({ ...OUTPUT, verdict: "mustBuy" }),
    price: () => reply({ ...OUTPUT, suggestedChecks: ["Offer Rs. 60,000."] }),
    verdict: () => reply({ ...OUTPUT, suggestedChecks: ["This is a good deal."] }),
    "visual claims without photos": () => reply(SEEN),
  };
  for (const [name, answer] of Object.entries(bad)) {
    const { seen, handle } = setup(LISTING, answer);
    const response = await handle(await post());
    equal([name, response.status, await response.json()], [name, 502, { reason: "ai-invalid-response" }]);
    equal(seen.uses, 1);
  }
});

Deno.test("reads a listing with the person's own login and no private fields", async () => {
  let asked: Request | undefined;
  const answerWith = (response: Response) => (url: string | URL | Request, init?: RequestInit) => {
    asked = new Request(url, init);
    return Promise.resolve(response);
  };
  const listing = await loadListing("p", "abc", LISTING_FIELD_MASK, "login", answerWith(Response.json({
    fields: {
      brand: { stringValue: "Redmi" }, batteryHealth: { integerValue: "91" }, ram: { nullValue: null },
      accessories: { arrayValue: { values: [{ stringValue: "Box" }] } }, photoUrls: { arrayValue: {} },
    },
  })));
  equal(listing, { brand: "Redmi", batteryHealth: 91, ram: null, accessories: ["Box"], photoUrls: [] });
  equal(asked!.headers.get("authorization"), "Bearer login");
  for (const field of ["sellerPhone", "sellerCity", "askingPrice", "originalPrice", "reasonForSelling"]) {
    ok(!asked!.url.includes(field) && !LISTING_FIELD_MASK.includes(field), field);
  }
  equal(await loadListing("p", "abc", LISTING_FIELD_MASK, "login", answerWith(new Response("{}", { status: 404 }))), undefined);
  await rejects(loadListing("p", "abc", LISTING_FIELD_MASK, "login", answerWith(new Response("{}", { status: 403 }))));
});

Deno.test("removes contact details but keeps phone specs", () => {
  for (const text of ["03001234567", "0300 123 4567", "+92 300 1234567", "35202-1234567-1", "a.b@mail.com"]) {
    equal(redactPersonal(text), "[removed]", text);
  }
  const specs = "8 GB RAM, 128 GB, 5000 mAh, 120 Hz, 2022 model, used 1.5 years, 91% battery";
  equal(redactPersonal(specs), specs);
});
