// Run with: deno test --no-lock (in this folder). Needs no Supabase project.
import { deepStrictEqual as equal } from "node:assert/strict";
import { createLocalJWKSet, exportJWK, generateKeyPair, SignJWT } from "jose";
import { createHandler, type Deps } from "./handler.ts";

const PROJECT = "test-project";
const { privateKey, publicKey } = await generateKeyPair("RS256");
const keys = createLocalJWKSet({ keys: [{ ...await exportJWK(publicKey), kid: "k", alg: "RS256" }] });

function token(claims: Record<string, unknown> = {}) {
  const now = Math.floor(Date.now() / 1000);
  return new SignJWT({
    sub: "buyer", email_verified: true, aud: PROJECT, iat: now, exp: now + 3600,
    iss: `https://securetoken.google.com/${PROJECT}`, ...claims,
  }).setProtectedHeader({ alg: "RS256", kid: "k" }).sign(privateKey);
}

function setup(deps: Partial<Deps> = {}) {
  const seen = { saved: [] as string[][], views: [] as string[][] };
  const handle = createHandler({
    projectId: PROJECT,
    keys,
    loadListing: (id) => Promise.resolve(id === "one" ? { sellerId: "seller", status: "active" } : undefined),
    save: (...args) => Promise.resolve(void seen.saved.push(args)),
    view: (...args) => {
      seen.views.push(args);
      return Promise.resolve({ result: "ok", phone: "03001234567" });
    },
    ...deps,
  });
  return { seen, handle };
}

function send(method: string, body: unknown, login?: string) {
  return new Request("https://x.test/seller-contact", {
    method, body: JSON.stringify(body), headers: login ? { authorization: `Bearer ${login}` } : {},
  });
}
async function answers(response: Response, status: number, body: unknown) {
  equal([response.status, await response.json()], [status, body]);
}

Deno.test("gives the number of the listing's seller", async () => {
  const { seen, handle } = setup();
  await answers(await handle(send("POST", { listingId: "one" }, await token())), 200, { phone: "03001234567" });
  equal(seen.views, [["buyer", "seller"]]);
});

Deno.test("gives no number without a valid, verified login", async () => {
  const { seen, handle } = setup();
  const body = { listingId: "one" };
  await answers(await handle(send("POST", body)), 401, { reason: "signed-out" });
  await answers(await handle(send("POST", body, await token({ aud: "other" }))), 401, { reason: "signed-out" });
  await answers(await handle(send("POST", body, await token({ email_verified: false }))), 403, { reason: "email-not-verified" });
  equal(seen.views, []);
});

Deno.test("only for a phone that is for sale", async () => {
  const { seen, handle } = setup();
  const login = await token();
  await answers(await handle(send("POST", { listingId: "gone" }, login)), 404, { reason: "listing-not-found" });
  for (const body of [null, {}, { listingId: 5 }, { listingId: "a/b" }, { sellerId: "seller" }]) {
    await answers(await handle(send("POST", body, login)), 400, { reason: "bad-request" });
  }
  const sold = setup({ loadListing: () => Promise.resolve({ sellerId: "seller", status: "sold" }) });
  await answers(await sold.handle(send("POST", { listingId: "one" }, login)), 409, { reason: "listing-not-active" });
  equal([...seen.views, ...sold.seen.views], []);
});

Deno.test("reports the daily limit and a seller without a number", async () => {
  const login = await token();
  for (const [result, status, reason] of [["limit", 429, "daily-limit"], ["no-contact", 404, "no-contact"]] as const) {
    const { handle } = setup({ view: () => Promise.resolve({ result }) });
    await answers(await handle(send("POST", { listingId: "one" }, login)), status, { reason });
  }
});

Deno.test("saves only your own number, and only a real one", async () => {
  const { seen, handle } = setup();
  const login = await token({ sub: "seller" });
  await answers(await handle(send("PUT", { phone: "03001234567", uid: "victim" }, login)), 200, { saved: true });
  for (const phone of [undefined, 5, "", "123", "0300 1234567", "1".repeat(16), "03001234567\n"]) {
    await answers(await handle(send("PUT", { phone }, login)), 400, { reason: "bad-phone" });
  }
  await answers(await handle(send("PUT", { phone: "03001234567" })), 401, { reason: "signed-out" });
  equal(seen.saved, [["seller", "03001234567"]]);
});
