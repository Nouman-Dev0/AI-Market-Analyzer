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
function user(uid, verified = true) {
  const now = Math.floor(Date.now() / 1000);
  const claims = {
    sub: uid, user_id: uid, email: `${uid}@example.com`, email_verified: verified, aud: PROJECT,
    iss: `https://securetoken.google.com/${PROJECT}`, iat: now, exp: now + 3600,
    firebase: { sign_in_provider: "password", identities: {} },
  };
  return `${encode({ alg: "none", typ: "JWT" })}.${encode(claims)}.`;
}
const ADMIN = "owner";
const SELLER = user("seller");
const BUYER = user("buyer");
const UNVERIFIED = user("seller", false);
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

/** Like set() in the app: [times] are server timestamps, [merge] keeps other fields except [remove]. */
function set(who, path, data, { times = [], merge = false, remove = [] } = {}) {
  const write = {
    update: { name: `${NAME}/${path}`, fields: fields(data) },
    updateTransforms: times.map((fieldPath) => ({ fieldPath, setToServerValue: "REQUEST_TIME" })),
    ...(merge && { updateMask: { fieldPaths: [...Object.keys(data), ...remove] } }),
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

/** A list of choices from the app, so that the rules cannot fall behind it. */
function choices(name) {
  const source = readFileSync(new URL("../../lib/core/constants.dart", import.meta.url), "utf8");
  const [, list] = source.match(new RegExp(`${name} = \\[([^\\]]+)\\]`));
  return [...list.matchAll(/'([^']+)'/g)].map((match) => match[1]);
}

/** Posting a new listing like the app does: the server sets createdAt. */
function post(who, path, { createdAt, ...data } = LISTING) {
  return set(who, path, data, { times: ["createdAt"] });
}

async function allowed(promise, what) {
  assert.equal(await promise, 200, what);
}
async function denied(promise, what) {
  assert.equal(await promise, 403, what);
}

const PHOTOS = "https://ikkkwaacmyoklxzqpqhq.supabase.co/storage/v1/object/public/listing-photos";
const PHOTO = `${PHOTOS}/seller/one/1797000000000_0a1b2c3d.jpg`;

const LISTING = {
  sellerId: "seller", sellerName: "Test Seller", sellerCity: "Lahore",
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
  await denied(post(NOBODY, "listings/two"));
  await denied(remove(NOBODY, "listings/one"));
  await denied(set(NOBODY, "users/seller", SIGNUP, { times: ["createdAt"] }));
});

test("signed-in people can browse listings", async () => {
  await allowed(get(BUYER, "listings/one"));
  await allowed(query(BUYER));
  await allowed(query(SELLER, "seller"));
});

test("only the seller can post, edit, sell or delete their listing", async () => {
  await allowed(post(SELLER, "listings/two"));
  await allowed(set(SELLER, "listings/two", { askingPrice: 25000 }, { merge: true }));
  await allowed(set(SELLER, "listings/two", { status: "sold" }, { merge: true }));
  await allowed(remove(SELLER, "listings/two"));

  await denied(post(BUYER, "listings/two"), "posting as someone else");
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
    "a phone number": { ...LISTING, sellerPhone: "03001234567" },
    "an extra field": { ...LISTING, verdict: "Must Buy" },
    "an empty model": { ...LISTING, model: "" },
    "a text price": { ...LISTING, askingPrice: "26500" },
    "a zero price": { ...LISTING, askingPrice: 0 },
    "a huge price": { ...LISTING, askingPrice: 10000001 },
    "a battery above 100": { ...LISTING, batteryHealth: 101 },
    "seven photos": { ...LISTING, photoUrls: Array(7).fill(PHOTO) },
    "a number as a photo": { ...LISTING, photoUrls: [123] },
    "a number as the last photo": { ...LISTING, photoUrls: [...Array(5).fill(PHOTO), 123] },
    "a photo from another site": { ...LISTING, photoUrls: ["https://example.com/p.jpg"] },
    "another site as the last photo": { ...LISTING, photoUrls: [PHOTO, "https://example.com/p.jpg"] },
    "another seller's photo": { ...LISTING, photoUrls: [PHOTO.replace("/seller/", "/buyer/")] },
    "a lookalike site": { ...LISTING, photoUrls: [PHOTO.replace(".co/", ".co.evil.example/")] },
    "a hidden second address": { ...LISTING, photoUrls: [`https://evil.example/ ${PHOTO}`] },
    "an empty photo": { ...LISTING, photoUrls: [""] },
    "a number as an accessory": { ...LISTING, accessories: ["Box", 5] },
    "a number as a payment option": { ...LISTING, paymentPreferences: [5] },
    "an unknown status": { ...LISTING, status: "hidden" },
    "an enormous description": { ...LISTING, description: "x".repeat(5001) },
  };
  for (const [what, data] of Object.entries(bad)) {
    await denied(post(SELLER, "listings/bad", data), what);
    await denied(set(SELLER, "listings/one", data), `${what}, when editing`);
  }
  await allowed(post(SELLER, "listings/full", {
    ...LISTING, ram: "6 GB", originalPrice: 45000, batteryHealth: 91,
    warranty: "None", repairHistory: "Never", reasonForSelling: "Upgrade",
    photoUrls: Array(6).fill(PHOTO),
    accessories: choices("kAccessories"), paymentPreferences: choices("kPaymentPreferences"),
  }), "every optional field, with every choice the app offers");
});

test("only verified people can post, but anyone can manage their own listing", async () => {
  await denied(post(UNVERIFIED, "listings/two"));
  await allowed(set(UNVERIFIED, "listings/one", { status: "sold" }, { merge: true }));
});

test("the server sets the date of a listing", async () => {
  for (const createdAt of [LISTING.createdAt, 4102444800000, 9000000000000000]) {
    await denied(set(SELLER, "listings/two", { ...LISTING, createdAt }), String(createdAt));
  }
});

test("an older listing without the newer fields can still be edited and sold", async () => {
  const { ram, originalPrice, batteryHealth, accessories, warranty, repairHistory,
    reasonForSelling, photoUrls, paymentPreferences, createdAt, ...old } = LISTING;
  await allowed(set(ADMIN, "listings/old", old));
  await allowed(set(SELLER, "listings/old", { askingPrice: 20000 }, { merge: true }));
  await allowed(set(SELLER, "listings/old", { status: "sold" }, { merge: true }));
  await denied(set(SELLER, "listings/old", { createdAt: 1 }, { merge: true }), "adding a date");
});

test("photos come from the app's storage, but an older listing keeps its own", async () => {
  const local = "http://10.0.2.2:9199/v0/b/b.appspot.com/o/listing_photos%2Fseller%2Fone%2F1.jpg?alt=media&token=a-b";
  await allowed(post(SELLER, "listings/local", { ...LISTING, photoUrls: [local, local] }));

  const photoUrls = ["https://example.com/old.jpg"];
  await allowed(set(ADMIN, "listings/old", { ...LISTING, photoUrls }));
  await allowed(set(SELLER, "listings/old", { ...LISTING, photoUrls, askingPrice: 20000 }));
  await denied(set(SELLER, "listings/old", { ...LISTING, photoUrls: [...photoUrls, PHOTO] }));
  await allowed(set(SELLER, "listings/old", { ...LISTING, photoUrls: [PHOTO] }));
});

test("an older listing can only be changed by removing its phone number", async () => {
  await allowed(set(ADMIN, "listings/old", { ...LISTING, sellerPhone: "03001234567" }));
  await denied(set(SELLER, "listings/old", { status: "sold" }, { merge: true }));
  await allowed(set(SELLER, "listings/old", { status: "sold" }, { merge: true, remove: ["sellerPhone"] }));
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

test("an interrupted signup can be finished later", async () => {
  await denied(set(SELLER, "users/seller", { fullName: "Test Seller" }, { merge: true }));
  await allowed(set(SELLER, "users/seller", PROFILE, { merge: true }));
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
