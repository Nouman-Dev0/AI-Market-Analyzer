// Run with: deno test --no-lock (in this folder). Needs no Supabase project.
import { deepStrictEqual as equal } from "node:assert/strict"; // Imports deepStrictEqual as equal from strict
import { createLocalJWKSet, exportJWK, generateKeyPair, SignJWT } from "jose"; // Imports createLocalJWKSet, exportJWK, generateKeyPair, SignJWT from jose
import { createHandler, type Deps } from "./handler.ts"; // Imports createHandler, Deps from handler.ts

const PROJECT = "test-project"; // A made-up project
const { privateKey, publicKey } = await generateKeyPair("RS256"); // Makes keys only for the tests
const keys = createLocalJWKSet({ keys: [{ ...await exportJWK(publicKey), kid: "k", alg: "RS256" }] }); // The public key used to check logins

function token(claims: Record<string, unknown> = {}) { // Makes a test login
  const now = Math.floor(Date.now() / 1000); // The current time in seconds
  return new SignJWT({ // Builds the login
    sub: "buyer", email_verified: true, aud: PROJECT, iat: now, exp: now + 3600, // A verified buyer, valid for an hour
    iss: `https://securetoken.google.com/${PROJECT}`, ...claims, // Comes from Firebase; can be changed
  }).setProtectedHeader({ alg: "RS256", kid: "k" }).sign(privateKey); // Signs it
}

function setup(deps: Partial<Deps> = {}) { // Prepares the function with fake parts
  const seen = { saved: [] as string[][], views: [] as string[][] }; // Remembers what was saved and shown
  const handle = createHandler({ // Builds the function
    projectId: PROJECT, // The made-up project
    keys, // The test keys
    loadListing: (id) => Promise.resolve(id === "one" ? { sellerId: "seller", status: "active" } : undefined), // Fake version of: load listing
    save: (...args) => Promise.resolve(void seen.saved.push(args)), // Fake version of: save
    view: (...args) => { // Fake version of: view
      seen.views.push(args); // Remembers who asked
      return Promise.resolve({ result: "ok", phone: "03001234567" }); // Returns a made-up number
    },
    ...deps, // Parts that this test replaces
  });
  return { seen, handle }; // Returns the function and its notes
}

function send(method: string, body: unknown, login?: string) { // Makes a test request
  return new Request("https://x.test/seller-contact", { // The address of the function
    method, body: JSON.stringify(body), headers: login ? { authorization: `Bearer ${login}` } : {}, // The data and the login
  });
}
async function answers(response: Response, status: number, body: unknown) { // Checks the answer of the function
  equal([response.status, await response.json()], [status, body]); // Checks that the result is as expected
}

Deno.test("gives the number of the listing's seller", async () => { // Test: gives the number of the listing's seller
  const { seen, handle } = setup(); // Prepares the function with fake parts
  await answers(await handle(send("POST", { listingId: "one" }, await token())), 200, { phone: "03001234567" }); // A verified buyer gets the number
  equal(seen.views, [["buyer", "seller"]]); // Checks that the result is as expected
});

Deno.test("gives no number without a valid, verified login", async () => { // Test: gives no number without a valid, verified login
  const { seen, handle } = setup(); // Prepares the function with fake parts
  const body = { listingId: "one" }; // A normal request
  await answers(await handle(send("POST", body)), 401, { reason: "signed-out" }); // Must be refused: no login
  await answers(await handle(send("POST", body, await token({ aud: "other" }))), 401, { reason: "signed-out" }); // Must be refused: login of another app
  await answers(await handle(send("POST", body, await token({ email_verified: false }))), 403, { reason: "email-not-verified" }); // Must be refused: email not verified
  equal(seen.views, []); // Checks that the result is as expected
});

Deno.test("only for a phone that is for sale", async () => { // Test: only for a phone that is for sale
  const { seen, handle } = setup(); // Prepares the function with fake parts
  const login = await token(); // A good login
  await answers(await handle(send("POST", { listingId: "gone" }, login)), 404, { reason: "listing-not-found" }); // Must be refused: listing does not exist
  for (const body of [null, {}, { listingId: 5 }, { listingId: "a/b" }, { sellerId: "seller" }]) { // Tries bad requests
    await answers(await handle(send("POST", body, login)), 400, { reason: "bad-request" }); // Must be refused: bad request
  }
  const sold = setup({ loadListing: () => Promise.resolve({ sellerId: "seller", status: "sold" }) }); // A phone that is sold
  await answers(await sold.handle(send("POST", { listingId: "one" }, login)), 409, { reason: "listing-not-active" }); // Must be refused: phone is sold
  equal([...seen.views, ...sold.seen.views], []); // Checks that the result is as expected
});

Deno.test("reports the daily limit and a seller without a number", async () => { // Test: reports the daily limit and a seller without a number
  const login = await token(); // A good login
  for (const [result, status, reason] of [["limit", 429, "daily-limit"], ["no-contact", 404, "no-contact"]] as const) { // Tries the limit and a seller without a number
    const { handle } = setup({ view: () => Promise.resolve({ result }) }); // The database gives this result
    await answers(await handle(send("POST", { listingId: "one" }, login)), status, { reason }); // Must be refused for this reason
  }
});

Deno.test("saves only your own number, and only a real one", async () => { // Test: saves only your own number, and only a real one
  const { seen, handle } = setup(); // Prepares the function with fake parts
  const login = await token({ sub: "seller" }); // The login of a seller
  await answers(await handle(send("PUT", { phone: "03001234567", uid: "victim" }, login)), 200, { saved: true }); // Saves the number; the other id is ignored
  for (const phone of [undefined, 5, "", "123", "0300 1234567", "1".repeat(16), "03001234567\n"]) { // Tries bad phone numbers
    await answers(await handle(send("PUT", { phone }, login)), 400, { reason: "bad-phone" }); // Must be refused: bad phone number
  }
  await answers(await handle(send("PUT", { phone: "03001234567" })), 401, { reason: "signed-out" }); // Must be refused: no login
  equal(seen.saved, [["seller", "03001234567"]]); // Checks that the result is as expected
});
