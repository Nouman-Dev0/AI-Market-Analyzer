// Tests ../firestore.rules. Needs the local backend (local_backend.cmd) running.
// Uses its own project id, so the accounts and listings you work with are safe.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { before, beforeEach, test } from "node:test";

const PROJECT = "demo-rules-test";
const HOST = "http://127.0.0.1:8080";
const DOCS = `/v1/projects/${PROJECT}/databases/(default)/documents`;
const NAME = DOCS.slice(4);

const encode = (value) => Buffer.from(JSON.stringify(value)).toString("base64url");
/** The emulator accepts unsigned tokens. */
function user(uid) {
  const now = Math.floor(Date.now() / 1000);
  const claims = {
    sub: uid, user_id: uid, email: `${uid}@example.com`, aud: PROJECT,
    iss: `https://securetoken.google.com/${PROJECT}`, iat: now, exp: now + 3600,
    firebase: { sign_in_provider: "password", identities: {} },
  };
  return `${encode({ alg: "none", typ: "JWT" })}.${encode(claims)}.`;
}
const ADMIN = "owner";
const SELLER = user("seller");
const BUYER = user("buyer");
const NOBODY = null;

async function call(who, method, path, body) {
  const response = await fetch(HOST + path, {
    method,
    headers: { "content-type": "application/json", ...(who && { authorization: `Bearer ${who}` }) },
    body: body && JSON.stringify(body),
  });
  await response.text();
  return response.status;
}

function value(v) {
  if (v === null) return { nullValue: null };
  if (typeof v === "string") return { stringValue: v };
  if (typeof v === "boolean") return { booleanValue: v };
  if (Array.isArray(v)) return { arrayValue: { values: v.map(value) } };
  return Number.isInteger(v) ? { integerValue: String(v) } : { doubleValue: v };
}
const fields = (data) => Object.fromEntries(Object.entries(data).map(([k, v]) => [k, value(v)]));

/** Like set() in the app: [times] are server timestamps, [merge] keeps other fields. */
function set(who, path, data, { times = [], merge = false } = {}) {
  const write = {
    update: { name: `${NAME}/${path}`, fields: fields(data) },
    updateTransforms: times.map((fieldPath) => ({ fieldPath, setToServerValue: "REQUEST_TIME" })),
    ...(merge && { updateMask: { fieldPaths: Object.keys(data) } }),
  };
  return call(who, "POST", `${DOCS}:commit`, { writes: [write] });
}
const get = (who, path) => call(who, "GET", `${DOCS}/${path}`);
const remove = (who, path) => call(who, "DELETE", `${DOCS}/${path}`);
const query = (who, sellerId) =>
  call(who, "POST", `${DOCS}:runQuery`, {
    structuredQuery: {
      from: [{ collectionId: "listings" }],
      ...(sellerId && {
        where: { fieldFilter: { field: { fieldPath: "sellerId" }, op: "EQUAL", value: value(sellerId) } },
      }),
    },
  });

async function allowed(promise, what) {
  assert.equal(await promise, 200, what);
}
async function denied(promise, what) {
  assert.equal(await promise, 403, what);
}

const LISTING = {
  sellerId: "seller", sellerName: "Test Seller", sellerCity: "Lahore", sellerPhone: "03001234567",
  brand: "Redmi", model: "12", storage: "128 GB", ptaStatus: "PTA approved",
  ageRange: "1 to 2 years", askingPrice: 26500, condition: "Good", knownDefects: "None",
  description: "Works well.", photoUrls: [], paymentPreferences: ["Cash on meeting"], ram: null,
  originalPrice: null, batteryHealth: null, accessories: [], warranty: null, repairHistory: null,
  reasonForSelling: null, status: "active", createdAt: 1797000000000,
};
const PROFILE = { fullName: "Test Seller", phone: "03001234567", city: "Lahore" };
const SIGNUP = { ...PROFILE, email: "seller@example.com", emailVerified: false };

before(async () => {
  const content = readFileSync(new URL("../../firestore.rules", import.meta.url), "utf8");
  const status = await call(ADMIN, "PUT", `/emulator/v1/projects/${PROJECT}:securityRules`, {
    rules: { files: [{ name: "firestore.rules", content }] },
  });
  assert.equal(status, 200, "the rules did not load");
});
beforeEach(async () => {
  await call(ADMIN, "DELETE", `/emulator/v1/projects/${PROJECT}/databases/(default)/documents`);
  await allowed(set(ADMIN, "listings/one", LISTING));
});

test("signed-out people can read and write nothing", async () => {
  await denied(get(NOBODY, "listings/one"));
  await denied(query(NOBODY));
  await denied(set(NOBODY, "listings/two", LISTING));
  await denied(remove(NOBODY, "listings/one"));
  await denied(set(NOBODY, "users/seller", SIGNUP, { times: ["createdAt"] }));
});

test("signed-in people can browse listings", async () => {
  await allowed(get(BUYER, "listings/one"));
  await allowed(query(BUYER));
  await allowed(query(SELLER, "seller"));
});

test("only the seller can post, edit, sell or delete their listing", async () => {
  await allowed(set(SELLER, "listings/two", LISTING));
  await allowed(set(SELLER, "listings/two", { ...LISTING, askingPrice: 25000 }));
  await allowed(set(SELLER, "listings/two", { status: "sold" }, { merge: true }));
  await allowed(remove(SELLER, "listings/two"));

  await denied(set(BUYER, "listings/two", LISTING), "posting as someone else");
  await denied(set(BUYER, "listings/one", { askingPrice: 1 }, { merge: true }), "editing");
  await denied(set(BUYER, "listings/one", { ...LISTING, sellerId: "buyer" }), "taking over");
  await denied(remove(BUYER, "listings/one"), "deleting");
});

test("a listing cannot be given away or re-dated", async () => {
  await denied(set(SELLER, "listings/one", { sellerId: "buyer" }, { merge: true }));
  await denied(set(SELLER, "listings/one", { createdAt: 1999000000000 }, { merge: true }));
});

test("rejects broken listings", async () => {
  const { model, ...noModel } = LISTING;
  const bad = {
    "a missing field": noModel,
    "an extra field": { ...LISTING, verdict: "Must Buy" },
    "an empty model": { ...LISTING, model: "" },
    "a text price": { ...LISTING, askingPrice: "26500" },
    "a zero price": { ...LISTING, askingPrice: 0 },
    "a huge price": { ...LISTING, askingPrice: 10000001 },
    "a battery above 100": { ...LISTING, batteryHealth: 101 },
    "seven photos": { ...LISTING, photoUrls: Array(7).fill("https://example.com/p.jpg") },
    "an unknown status": { ...LISTING, status: "hidden" },
    "an enormous description": { ...LISTING, description: "x".repeat(5001) },
  };
  for (const [what, data] of Object.entries(bad)) {
    await denied(set(SELLER, "listings/bad", data), what);
  }
  await allowed(set(SELLER, "listings/full", {
    ...LISTING, ram: "6 GB", originalPrice: 45000, batteryHealth: 91, accessories: ["Box"],
    warranty: "None", repairHistory: "Never", reasonForSelling: "Upgrade",
    photoUrls: Array(6).fill("https://example.com/p.jpg"),
  }), "every optional field");
});

test("a profile is private to its owner", async () => {
  await allowed(set(SELLER, "users/seller", SIGNUP, { times: ["createdAt"] }), "signup");
  await allowed(get(SELLER, "users/seller"));
  await allowed(set(SELLER, "users/seller", { ...PROFILE, city: "Karachi" }, { merge: true }));

  await denied(get(BUYER, "users/seller"));
  await denied(call(BUYER, "GET", `${DOCS}/users`), "listing all users");
  await denied(set(BUYER, "users/seller", PROFILE, { merge: true }));
  await denied(set(SELLER, "users/seller", { emailVerified: true }, { merge: true }));
  await denied(set(SELLER, "users/seller", { email: "other@example.com" }, { merge: true }));
});

test("signup cannot claim another email or a verified one", async () => {
  const times = ["createdAt"];
  await denied(set(SELLER, "users/seller", { ...SIGNUP, email: "boss@example.com" }, { times }));
  await denied(set(SELLER, "users/seller", { ...SIGNUP, emailVerified: true }, { times }));
  await allowed(set(SELLER, "users/seller", { ...SIGNUP, email: "Seller@Example.com" }, { times }),
    "typed with capitals");
});

test("saved phones are private to their owner", async () => {
  const path = "users/buyer/savedListings/one";
  await allowed(set(BUYER, path, {}, { times: ["savedAt"] }));
  await allowed(call(BUYER, "GET", `${DOCS}/users/buyer/savedListings`));
  await denied(call(SELLER, "GET", `${DOCS}/users/buyer/savedListings`));
  await denied(set(SELLER, path, {}, { times: ["savedAt"] }));
  await denied(set(BUYER, path, { note: "x" }, { times: ["savedAt"] }));
  await allowed(remove(BUYER, path));
});

test("the AI limit and anything unknown are closed to the app", async () => {
  await allowed(set(ADMIN, "aiUsage/buyer", { day: "2026-12-15", count: 20 }));
  await denied(get(BUYER, "aiUsage/buyer"));
  await denied(set(BUYER, "aiUsage/buyer", { count: 0 }, { merge: true }));
  await denied(remove(BUYER, "aiUsage/buyer"));
  await denied(set(BUYER, "orders/one", { buyerId: "buyer" }));
});
