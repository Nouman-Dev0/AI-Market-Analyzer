// Run with: deno test --no-lock (in this folder). Never calls the real Gemini.
import { deepStrictEqual as equal, ok, rejects } from "node:assert/strict"; // Imports deepStrictEqual as equal, ok, rejects from strict
import { createLocalJWKSet, exportJWK, generateKeyPair, SignJWT } from "jose"; // Imports createLocalJWKSet, exportJWK, generateKeyPair, SignJWT from jose
import { loadListing } from "../_shared/firestore.ts"; // Imports loadListing from firestore.ts
import { createHandler, type Deps } from "./handler.ts"; // Imports createHandler, Deps from handler.ts
import { LISTING_FIELD_MASK, redactPersonal } from "./listing.ts"; // Imports LISTING_FIELD_MASK, redactPersonal from listing.ts
import { photoPath } from "./photos.ts"; // Imports photoPath from photos.ts

const PROJECT = "test-project"; // A made-up project
const { privateKey, publicKey } = await generateKeyPair("RS256"); // Makes keys only for the tests
const keys = createLocalJWKSet({ keys: [{ ...await exportJWK(publicKey), kid: "k", alg: "RS256" }] }); // The public key used to check logins

function token(claims: Record<string, unknown> = {}) { // Makes a test login
  const now = Math.floor(Date.now() / 1000); // The current time in seconds
  return new SignJWT({ // Builds the login
    sub: "buyer1", email_verified: true, aud: PROJECT, iat: now, exp: now + 3600, // A verified buyer, valid for an hour
    iss: `https://securetoken.google.com/${PROJECT}`, ...claims, // Comes from Firebase; can be changed
  }).setProtectedHeader({ alg: "RS256", kid: "k" }).sign(privateKey); // Signs it
}

const ID = "AbCdEf0123456789wxyz"; // A made-up listing id
const PUBLIC = "https://abc.supabase.co/storage/v1/object/public/listing-photos"; // The start of every photo link
const LISTING = { // A listing with many private facts in it
  sellerId: "seller1", sellerName: "Ayesha Khan", sellerCity: "Lahore", sellerPhone: "03001234567", // Sets several facts at once
  brand: "Samsung", model: "Galaxy S21", storage: "128 GB", ptaStatus: "PTA approved", // Sets several facts at once
  ageRange: "1 to 2 years", askingPrice: 87654, condition: "Good", knownDefects: "None", // Sets several facts at once
  description: "Screen replaced once. Call Ayesha Khan on 0300-1234567 or ayesha@example.com, " + // A description with personal details
    "https://evil.example/x IMEI 356938035643809. Final Rs. 85,000.", // Text used by this test
  photoUrls: [] as string[], batteryHealth: 91, accessories: ["Box", "Charger"], status: "active", // Sets the photo links
};
const OUTPUT = { // A good answer of Gemini
  possibleMismatches: ["Known defects says none, but the description mentions a replaced screen."], // Sets possible contradictions
  unverifiedClaims: ["Battery health of 91 percent is the seller's claim."], // Sets claims that cannot be confirmed
  suggestedChecks: ["Check the touch response across the whole screen."], // Sets things to check in person
};
const SEEN = { ...OUTPUT, photosShowPhone: true, visibleObservations: ["The back glass shows a scratch."] }; // An answer about photos

function reply(output: unknown, finishReason = "STOP"): Response { // Makes a Gemini answer
  const text = typeof output === "string" ? output : JSON.stringify(output); // The answer as text
  return Response.json({ candidates: [{ finishReason, content: { parts: [{ text }] } }] }); // Puts it in the form Gemini uses
}

function setup(listing: object | undefined = LISTING, answer: () => Response | Promise<Response> = () => reply(OUTPUT), deps: Partial<Deps> = {}) { // Prepares the function with fake parts
  const seen = { uses: 0, calls: [] as { url: string; body: string }[], paths: [] as string[] }; // Remembers what was used
  const handle = createHandler({ // Builds the function
    projectId: PROJECT, // The made-up project
    keys, // The test keys
    loadListing: () => Promise.resolve(listing as Record<string, unknown> | undefined), // Fake version of: load listing
    takeUse: () => Promise.resolve((seen.uses++, "ok")), // Fake version of: take use
    returnUse: () => Promise.resolve(void seen.uses--), // Fake version of: return use
    download: (path) => { // Fake version of: download
      seen.paths.push(path); // Remembers which photo was asked for
      return Promise.resolve(new Uint8Array([1, 2, 3])); // Returns a tiny fake photo
    },
    geminiKey: () => "test-key", // Fake version of: gemini key
    fetch: (url, init) => { // Fake version of: fetch
      seen.calls.push({ url: String(url), body: String(init?.body) }); // Remembers what was sent
      return Promise.resolve().then(answer); // Returns the fake answer
    },
    ...deps, // Parts that this test replaces
  });
  return { seen, handle }; // Returns the function and its notes
}

async function post(body: unknown = { listingId: ID }, auth?: string | null) { // Makes a test request
  const login = auth === undefined ? await token() : auth; // With a login, or without one
  return new Request("https://x.test/analyze-listing", { // The request
    method: "POST", body: JSON.stringify(body), headers: login ? { authorization: `Bearer ${login}` } : {}, // The data and the login
  });
}
async function refused(response: Response, status: number, reason: string) { // Checks that a request was refused
  equal([response.status, await response.json()], [status, { reason }]); // Checks that the result is as expected
}

Deno.test("refuses people who are not logged in or verified, before loading anything", async () => { // Test: refuses people who are not logged in or verified, before loading anything
  const { seen, handle } = setup(LISTING, undefined, { // Prepares the function with fake parts
    loadListing: () => { throw new Error("listing was loaded"); }, // Fake version of: load listing
  });
  await refused(await handle(await post(undefined, null)), 401, "signed-out"); // Must be refused: signed out
  await refused(await handle(await post(undefined, "abc")), 401, "signed-out"); // Must be refused: signed out
  await refused(await handle(await post(undefined, await token({ aud: "other" }))), 401, "signed-out"); // Must be refused: signed out
  await refused(await handle(await post(undefined, await token({ email_verified: false }))), 403, "email-not-verified"); // Must be refused: email not verified
  for (const body of [null, "abc", [ID], {}, { listingId: 5 }, { listingId: "a/b" }, { listingId: ".." }, // Tries several bad requests
    { listingId: "__all__" }, { listingId: "a".repeat(65) }, { listingId: ID, photoUrls: [] }]) { // More bad requests
    await refused(await handle(await post(body)), 400, "invalid-listing-id"); // Must be refused: invalid listing id
  }
  equal([seen.uses, seen.calls.length], [0, 0]); // Checks that the result is as expected
});

Deno.test("missing and sold listings use nothing", async () => { // Test: missing and sold listings use nothing
  const missing = setup(undefined, undefined, { loadListing: () => Promise.resolve(undefined) }); // A listing that does not exist
  await refused(await missing.handle(await post()), 404, "listing-not-found"); // Must be refused: listing not found
  const sold = setup({ ...LISTING, status: "sold" }); // A phone that is sold
  await refused(await sold.handle(await post()), 409, "listing-not-active"); // Must be refused: listing not active
  equal([missing.seen.uses, sold.seen.uses, sold.seen.calls.length], [0, 0, 0]); // Checks that the result is as expected
});

Deno.test("stops at the daily limits", async () => { // Test: stops at the daily limits
  for (const [limit, status, reason] of [["user-limit", 429, "daily-limit"], ["total-limit", 503, "ai-unavailable"]] as const) { // Tries both limits
    const { seen, handle } = setup(LISTING, undefined, { takeUse: () => Promise.resolve(limit) }); // Prepares the function with fake parts
    await refused(await handle(await post()), status, reason); // Must be refused for this reason
    equal(seen.calls.length, 0); // Checks that the result is as expected
  }
});

Deno.test("sends only allowed fields, and only to Gemini", async () => { // Test: sends only allowed fields, and only to Gemini
  const { seen, handle } = setup(); // Prepares the function with fake parts
  const response = await handle(await post()); // Sends a request
  equal(await response.json(), { // Checks that the result is as expected
    listingId: ID, imageStatus: "unavailable", imagesAnalyzed: 0, photosShowPhone: false, // Sets the listing's id
    visibleObservations: [], ...OUTPUT, // Sets what the photos show
  });
  equal([seen.calls.length, seen.uses], [1, 1]); // Checks that the result is as expected
  const [{ url, body }] = seen.calls; // What was sent to Gemini
  equal(new URL(url).host, "generativelanguage.googleapis.com"); // Checks that the result is as expected
  for (const secret of ["Ayesha", "Khan", "1234567", "example.com", "evil.example", "356938035643809", // None of these may be sent
    "Lahore", "seller1", "87654", "85,000", "buyer1", "test-key"]) { // More private facts
    ok(!(url + body).includes(secret), `${secret} was sent`); // Checks that this is true
  }
  for (const wanted of ["Samsung", "Galaxy S21", "128 GB", "Screen replaced once", "91", "Charger"]) { // These must be sent
    ok(body.includes(wanted), `${wanted} was not sent`); // Checks that this is true
  }
});

Deno.test("sends the listing's own photos in order and opens no other address", async () => { // Test: sends the listing's own photos in order and opens no other address
  const photoUrls = [`${PUBLIC}/seller1/${ID}/2.jpg`, `${PUBLIC}/seller1/${ID}/1.png`]; // Two good photo links
  const all = setup({ ...LISTING, photoUrls }, () => reply(SEEN)); // A listing with two photos
  const result = await (await all.handle(await post())).json(); // The answer
  equal([result.imageStatus, result.imagesAnalyzed, result.photosShowPhone], ["analyzed", 2, true]); // Checks that the result is as expected
  equal(all.seen.paths, [`seller1/${ID}/2.jpg`, `seller1/${ID}/1.png`]); // Checks that the result is as expected
  const images = JSON.parse(all.seen.calls[0].body).contents[0].parts.slice(1); // The photos sent to Gemini
  equal(images, ["image/jpeg", "image/png"].map((mimeType) => ({ inlineData: { mimeType, data: "AQID" } }))); // Checks that the result is as expected

  const some = setup({ ...LISTING, photoUrls: [...photoUrls, "http://169.254.169.254/x.jpg"] }, () => reply(SEEN)); // One of the links is bad
  equal((await (await some.handle(await post())).json()).imageStatus, "partial"); // Checks that the result is as expected
  equal(some.seen.paths.length, 2); // Checks that the result is as expected

  for (const url of [5, "", `${PUBLIC}/victim/${ID}/1.jpg`, `${PUBLIC}/seller1/../victim/1.jpg`, // Tries several bad links
    `${PUBLIC}/seller1/${ID}/1.jpg?x`, `https://evil.example/?${PUBLIC}/seller1/${ID}/1.jpg`, // More bad links
    `https://evil.example/storage/v1/object/public/listing-photos/seller1/${ID}/1.jpg`]) { // A link to another website
    equal(photoPath(url, "seller1"), null, String(url)); // Checks that the result is as expected
  }
});

Deno.test("a storage failure is not blamed on the seller and uses nothing", async () => { // Test: a storage failure is not blamed on the seller and uses nothing
  const photoUrls = [`${PUBLIC}/seller1/${ID}/1.jpg`]; // One good photo link
  const { seen, handle } = setup({ ...LISTING, photoUrls }, undefined, { // Prepares the function with fake parts
    download: () => Promise.reject(new Error("down")), // Fake version of: download
  });
  await refused(await handle(await post()), 500, "server-error"); // Must be refused: server error
  equal([seen.uses, seen.calls.length], [0, 0]); // Checks that the result is as expected
});

Deno.test("tries again after a lost connection or an overloaded Gemini", async () => { // Test: tries again after a lost connection or an overloaded Gemini
  let calls = 0; // How often Gemini was asked
  const { seen, handle } = setup(LISTING, () => { // Prepares the function with fake parts
    calls++; // Counts the call
    if (calls === 1) throw new TypeError("connection lost"); // The first time there is no connection
    return calls === 2 ? new Response("busy", { status: 503 }) : reply(OUTPUT); // The second time it is busy, then it works
  });
  equal((await handle(await post())).status, 200); // Checks that the result is as expected
  equal([calls, seen.uses], [3, 1]); // Checks that the result is as expected
});

Deno.test("gives the use back when Gemini could not be reached", async () => { // Test: gives the use back when Gemini could not be reached
  for (const [status, calls] of [[400, 1], [403, 1], [429, 1], [503, 3]]) { // Tries several error numbers
    const { seen, handle } = setup(LISTING, () => new Response("key=test-key", { status })); // Prepares the function with fake parts
    await refused(await handle(await post()), 503, "ai-unavailable"); // Must be refused: ai unavailable
    equal([seen.calls.length, seen.uses], [calls, 0], String(status)); // Checks that the result is as expected
  }
});

Deno.test("a timeout stops the request and still counts", async () => { // Test: a timeout stops the request and still counts
  const { seen, handle } = setup(LISTING, undefined, { // Prepares the function with fake parts
    timeoutMs: 20, // Waits only 20 milliseconds
    fetch: (_url, init) => new Promise((_, reject) => // A Gemini that never answers
      init!.signal!.addEventListener("abort", () => reject(init!.signal!.reason))), // Ends only when the time is over
  });
  await refused(await handle(await post()), 504, "ai-timeout"); // Must be refused: ai timeout
  equal(seen.uses, 1); // Checks that the result is as expected
});

Deno.test("refuses bad Gemini answers instead of passing them on", async () => { // Test: refuses bad Gemini answers instead of passing them on
  const bad: Record<string, () => Response> = { // Answers that must not be accepted
    "envelope is not JSON": () => new Response("oops"), // Bad answer to test: envelope is not JSON
    blocked: () => Response.json({ promptFeedback: { blockReason: "SAFETY" } }), // Bad answer to test: blocked
    "cut off": () => reply(OUTPUT, "MAX_TOKENS"), // Bad answer to test: cut off
    "output is not JSON": () => reply("Looks fine to me"), // Bad answer to test: output is not JSON
    "missing list": () => reply({ ...OUTPUT, suggestedChecks: undefined }), // Bad answer to test: missing list
    "too many items": () => reply({ ...OUTPUT, suggestedChecks: Array(9).fill("Check it.") }), // Bad answer to test: too many items
    "everything empty": () => reply({ possibleMismatches: [], unverifiedClaims: [], suggestedChecks: [] }), // Bad answer to test: everything empty
    "extra field": () => reply({ ...OUTPUT, verdict: "mustBuy" }), // Bad answer to test: extra field
    price: () => reply({ ...OUTPUT, suggestedChecks: ["Offer Rs. 60,000."] }), // Bad answer to test: price
    verdict: () => reply({ ...OUTPUT, suggestedChecks: ["This is a good deal."] }), // Bad answer to test: verdict
    "visual claims without photos": () => reply(SEEN), // Bad answer to test: visual claims without photos
  };
  for (const [name, answer] of Object.entries(bad)) { // Tries every bad answer
    const { seen, handle } = setup(LISTING, answer); // Prepares the function with fake parts
    const response = await handle(await post()); // Sends a request
    equal([name, response.status, await response.json()], [name, 502, { reason: "ai-invalid-response" }]); // Checks that the result is as expected
    equal(seen.uses, 1); // Checks that the result is as expected
  }
});

Deno.test("reads a listing with the person's own login and no private fields", async () => { // Test: reads a listing with the person's own login and no private fields
  let asked: Request | undefined; // The request that was sent
  const answerWith = (response: Response) => (url: string | URL | Request, init?: RequestInit) => { // Makes a fake web client with a fixed answer
    asked = new Request(url, init); // Remembers the request
    return Promise.resolve(response); // Returns the fixed answer
  };
  const listing = await loadListing("p", "abc", LISTING_FIELD_MASK, "login", answerWith(Response.json({ // Loads a listing from a fake database
    fields: { // The stored fields
      brand: { stringValue: "Redmi" }, batteryHealth: { integerValue: "91" }, ram: { nullValue: null }, // Sets the phone brand
      accessories: { arrayValue: { values: [{ stringValue: "Box" }] } }, photoUrls: { arrayValue: {} }, // Sets the included accessories
    },
  })));
  equal(listing, { brand: "Redmi", batteryHealth: 91, ram: null, accessories: ["Box"], photoUrls: [] }); // Checks that the result is as expected
  equal(asked!.headers.get("authorization"), "Bearer login"); // Checks that the result is as expected
  for (const field of ["sellerPhone", "sellerCity", "askingPrice", "originalPrice", "reasonForSelling"]) { // None of these fields may be asked for
    ok(!asked!.url.includes(field) && !LISTING_FIELD_MASK.includes(field), field); // Checks that this is true
  }
  equal(await loadListing("p", "abc", LISTING_FIELD_MASK, "login", answerWith(new Response("{}", { status: 404 }))), undefined); // Checks that the result is as expected
  await rejects(loadListing("p", "abc", LISTING_FIELD_MASK, "login", answerWith(new Response("{}", { status: 403 })))); // A database error must not be hidden
});

Deno.test("removes contact details but keeps phone specs", () => { // Test: removes contact details but keeps phone specs
  for (const text of ["03001234567", "0300 123 4567", "+92 300 1234567", "35202-1234567-1", "a.b@mail.com"]) { // Tries different phone numbers, an ID number and an email
    equal(redactPersonal(text), "[removed]", text); // Checks that the result is as expected
  }
  const specs = "8 GB RAM, 128 GB, 5000 mAh, 120 Hz, 2022 model, used 1.5 years, 91% battery"; // Facts about a phone that must stay
  equal(redactPersonal(specs), specs); // Checks that the result is as expected
});
