// Tests ../firestore.rules. Needs the local backend (local_backend.cmd) running.
// Uses its own project id, so the accounts and listings you work with are safe.
import assert from "node:assert/strict"; // Imports assert from strict
import { readFileSync } from "node:fs"; // Imports readFileSync from node:fs
import { before, beforeEach, test } from "node:test"; // Imports before, beforeEach, test from node:test

const PROJECT = "demo-rules-test"; // A made-up project
const HOST = "http://127.0.0.1:8080"; // The address of the local database
const DOCS = `/v1/projects/${PROJECT}/databases/(default)/documents`; // The path to the documents
const NAME = DOCS.slice(4); // The path without the version

const encode = (value) => Buffer.from(JSON.stringify(value)).toString("base64url"); // Writes data the way logins are written
/** The emulator accepts unsigned tokens. */
function user(uid, verified = true) { // Makes a test login
  const now = Math.floor(Date.now() / 1000); // The current time in seconds
  const claims = { // The facts in the login
    sub: uid, user_id: uid, email: `${uid}@example.com`, email_verified: verified, aud: PROJECT, // Who it is, and whether the email is verified
    iss: `https://securetoken.google.com/${PROJECT}`, iat: now, exp: now + 3600, // Comes from Firebase; valid for an hour
    firebase: { sign_in_provider: "password", identities: {} }, // Logged in with a password
  };
  return `${encode({ alg: "none", typ: "JWT" })}.${encode(claims)}.`; // Returns the login; the local database needs no signature
}
const ADMIN = "owner"; // May do everything, only in the local database
const SELLER = user("seller"); // A seller
const BUYER = user("buyer"); // A buyer
const UNVERIFIED = user("seller", false); // A seller without a verified email
const NOBODY = null; // Nobody is logged in

async function call(who, method, path, body) { // Sends a request to the local database
  const response = await fetch(HOST + path, { // Sends it and waits
    method, // The kind of request
    headers: { "content-type": "application/json", ...(who && { authorization: `Bearer ${who}` }) }, // JSON data, and the login if there is one
    body: body && JSON.stringify(body), // The data, if there is any
  });
  await response.text(); // Reads the answer to the end
  return response.status; // Returns the answer number
}

function value(v) { // Writes a value the way the database wants it
  if (v === null) return { nullValue: null }; // Nothing
  if (typeof v === "string") return { stringValue: v }; // A text
  if (typeof v === "boolean") return { booleanValue: v }; // Yes or no
  if (Array.isArray(v)) return { arrayValue: { values: v.map(value) } }; // A list
  return Number.isInteger(v) ? { integerValue: String(v) } : { doubleValue: v }; // A whole number or another number
}
const fields = (data) => Object.fromEntries(Object.entries(data).map(([k, v]) => [k, value(v)])); // Writes all fields of a document

/** Like set() in the app: [times] are server timestamps, [merge] keeps other fields except [remove]. */
function set(who, path, data, { times = [], merge = false, remove = [] } = {}) { // Saves a document
  const write = { // What should be saved
    update: { name: `${NAME}/${path}`, fields: fields(data) }, // The document and its fields
    updateTransforms: times.map((fieldPath) => ({ fieldPath, setToServerValue: "REQUEST_TIME" })), // Dates that the server sets
    ...(merge && { updateMask: { fieldPaths: [...Object.keys(data), ...remove] } }), // Changes only these fields
  };
  return call(who, "POST", `${DOCS}:commit`, { writes: [write] }); // Sends it
}
const get = (who, path) => call(who, "GET", `${DOCS}/${path}`); // Reads a document
const remove = (who, path) => call(who, "DELETE", `${DOCS}/${path}`); // Deletes a document
const query = (who, sellerId) => // Searches for listings
  call(who, "POST", `${DOCS}:runQuery`, { // Sends the search
    structuredQuery: { // The search
      from: [{ collectionId: "listings" }], // Looks in the listings
      ...(sellerId && { // When a seller is given
        where: { fieldFilter: { field: { fieldPath: "sellerId" }, op: "EQUAL", value: value(sellerId) } }, // only listings of this seller
      }),
    },
  });

/** A list of choices from the app, so that the rules cannot fall behind it. */
function choices(name) { // Reads the choices from the app's own code
  const source = readFileSync(new URL("../../lib/core/constants.dart", import.meta.url), "utf8"); // Opens the file with the fixed values
  const [, list] = source.match(new RegExp(`${name} = \\[([^\\]]+)\\]`)); // Finds the list with this name
  return [...list.matchAll(/'([^']+)'/g)].map((match) => match[1]); // Returns the choices in it
}

/** Posting a new listing like the app does: the server sets createdAt. */
function post(who, path, { createdAt, ...data } = LISTING) { // Posts a listing
  return set(who, path, data, { times: ["createdAt"] }); // The server sets the date
}

async function allowed(promise, what) { // Checks that something is allowed
  assert.equal(await promise, 200, what); // Checks that both values are the same
}
async function denied(promise, what) { // Checks that something is refused
  assert.equal(await promise, 403, what); // Checks that both values are the same
}

const PHOTOS = "https://ikkkwaacmyoklxzqpqhq.supabase.co/storage/v1/object/public/listing-photos"; // The start of every photo link
const PHOTO = `${PHOTOS}/seller/one/1797000000000_0a1b2c3d.jpg`; // A good photo link

const LISTING = { // A listing with many private facts in it
  sellerId: "seller", sellerName: "Test Seller", sellerCity: "Lahore", // Sets several facts at once
  brand: "Redmi", model: "12", storage: "128 GB", ptaStatus: "PTA approved", // Sets several facts at once
  ageRange: "1 to 2 years", askingPrice: 26500, condition: "Good", knownDefects: "None", // Sets several facts at once
  description: "Works well.", photoUrls: [], paymentPreferences: ["Cash on meeting"], ram: null, // Sets several facts at once
  originalPrice: null, batteryHealth: null, accessories: [], warranty: null, repairHistory: null, // Sets several facts at once
  reasonForSelling: null, status: "active", createdAt: 1797000000000, // Sets several facts at once
};
const PROFILE = { fullName: "Test Seller", phone: "03001234567", city: "Lahore" }; // A good profile
const SIGNUP = { ...PROFILE, email: "seller@example.com", emailVerified: false }; // A profile right after signing up

before(async () => { // Runs once, before all tests
  const content = readFileSync(new URL("../../firestore.rules", import.meta.url), "utf8"); // Reads the real rules of the app
  const status = await call(ADMIN, "PUT", `/emulator/v1/projects/${PROJECT}:securityRules`, { // Loads them into the local database
    rules: { files: [{ name: "firestore.rules", content }] }, // The text of the rules
  });
  assert.equal(status, 200, "the rules did not load"); // Checks that both values are the same
});
beforeEach(async () => { // Runs before each test
  await call(ADMIN, "DELETE", `/emulator/v1/projects/${PROJECT}/databases/(default)/documents`); // Empties the local database
  await allowed(set(ADMIN, "listings/one", LISTING)); // This must be allowed
});

test("signed-out people can read and write nothing", async () => { // Test: signed-out people can read and write nothing
  await denied(get(NOBODY, "listings/one")); // This must be refused
  await denied(query(NOBODY)); // This must be refused
  await denied(post(NOBODY, "listings/two")); // This must be refused
  await denied(remove(NOBODY, "listings/one")); // This must be refused
  await denied(set(NOBODY, "users/seller", SIGNUP, { times: ["createdAt"] })); // This must be refused
});

test("signed-in people can browse listings", async () => { // Test: signed-in people can browse listings
  await allowed(get(BUYER, "listings/one")); // This must be allowed
  await allowed(query(BUYER)); // This must be allowed
  await allowed(query(SELLER, "seller")); // This must be allowed
});

test("only the seller can post, edit, sell or delete their listing", async () => { // Test: only the seller can post, edit, sell or delete their listing
  await allowed(post(SELLER, "listings/two")); // This must be allowed
  await allowed(set(SELLER, "listings/two", { askingPrice: 25000 }, { merge: true })); // This must be allowed
  await allowed(set(SELLER, "listings/two", { status: "sold" }, { merge: true })); // This must be allowed
  await allowed(remove(SELLER, "listings/two")); // This must be allowed

  await denied(post(BUYER, "listings/two"), "posting as someone else"); // This must be refused
  await denied(set(BUYER, "listings/one", { askingPrice: 1 }, { merge: true }), "editing"); // This must be refused
  await denied(set(BUYER, "listings/one", { ...LISTING, sellerId: "buyer" }), "taking over"); // This must be refused
  await denied(remove(BUYER, "listings/one"), "deleting"); // This must be refused
});

test("a listing cannot be given away or re-dated", async () => { // Test: a listing cannot be given away or re-dated
  await denied(set(SELLER, "listings/one", { sellerId: "buyer" }, { merge: true })); // This must be refused
  await denied(set(SELLER, "listings/one", { createdAt: 1999000000000 }, { merge: true })); // This must be refused
});

test("rejects broken listings", async () => { // Test: rejects broken listings
  const { model, ...noModel } = LISTING; // A listing without the model
  const bad = { // Listings that must be refused
    "a missing field": noModel, // Example to test: a missing field
    "a phone number": { ...LISTING, sellerPhone: "03001234567" }, // Example to test: a phone number
    "an extra field": { ...LISTING, verdict: "Must Buy" }, // Example to test: an extra field
    "an empty model": { ...LISTING, model: "" }, // Example to test: an empty model
    "a text price": { ...LISTING, askingPrice: "26500" }, // Example to test: a text price
    "a zero price": { ...LISTING, askingPrice: 0 }, // Example to test: a zero price
    "a huge price": { ...LISTING, askingPrice: 10000001 }, // Example to test: a huge price
    "a battery above 100": { ...LISTING, batteryHealth: 101 }, // Example to test: a battery above 100
    "seven photos": { ...LISTING, photoUrls: Array(7).fill(PHOTO) }, // Example to test: seven photos
    "a number as a photo": { ...LISTING, photoUrls: [123] }, // Example to test: a number as a photo
    "a number as the last photo": { ...LISTING, photoUrls: [...Array(5).fill(PHOTO), 123] }, // Example to test: a number as the last photo
    "a photo from another site": { ...LISTING, photoUrls: ["https://example.com/p.jpg"] }, // Example to test: a photo from another site
    "another site as the last photo": { ...LISTING, photoUrls: [PHOTO, "https://example.com/p.jpg"] }, // Example to test: another site as the last photo
    "another seller's photo": { ...LISTING, photoUrls: [PHOTO.replace("/seller/", "/buyer/")] }, // Example to test: another seller's photo
    "a lookalike site": { ...LISTING, photoUrls: [PHOTO.replace(".co/", ".co.evil.example/")] }, // Example to test: a lookalike site
    "a hidden second address": { ...LISTING, photoUrls: [`https://evil.example/ ${PHOTO}`] }, // Example to test: a hidden second address
    "an empty photo": { ...LISTING, photoUrls: [""] }, // Example to test: an empty photo
    "a number as an accessory": { ...LISTING, accessories: ["Box", 5] }, // Example to test: a number as an accessory
    "a number as a payment option": { ...LISTING, paymentPreferences: [5] }, // Example to test: a number as a payment option
    "an unknown status": { ...LISTING, status: "hidden" }, // Example to test: an unknown status
    "an enormous description": { ...LISTING, description: "x".repeat(5001) }, // Example to test: an enormous description
  };
  for (const [what, data] of Object.entries(bad)) { // Tries each of them
    await denied(post(SELLER, "listings/bad", data), what); // This must be refused
    await denied(set(SELLER, "listings/one", data), `${what}, when editing`); // This must be refused
  }
  await allowed(post(SELLER, "listings/full", { // This must be allowed
    ...LISTING, ram: "6 GB", originalPrice: 45000, batteryHealth: 91, // A listing with all extra facts
    warranty: "None", repairHistory: "Never", reasonForSelling: "Upgrade", // Sets several facts at once
    photoUrls: Array(6).fill(PHOTO), // Sets the photo links
    accessories: choices("kAccessories"), paymentPreferences: choices("kPaymentPreferences"), // Sets the included accessories
  }), "every optional field, with every choice the app offers"); // This must be allowed
});

test("only verified people can post, but anyone can manage their own listing", async () => { // Test: only verified people can post, but anyone can manage their own listing
  await denied(post(UNVERIFIED, "listings/two")); // This must be refused
  await allowed(set(UNVERIFIED, "listings/one", { status: "sold" }, { merge: true })); // This must be allowed
});

test("the server sets the date of a listing", async () => { // Test: the server sets the date of a listing
  for (const createdAt of [LISTING.createdAt, 4102444800000, 9000000000000000]) { // Tries dates that the app made up
    await denied(set(SELLER, "listings/two", { ...LISTING, createdAt }), String(createdAt)); // This must be refused
  }
});

test("an older listing without the newer fields can still be edited and sold", async () => { // Test: an older listing without the newer fields can still be edited and sold
  const { ram, originalPrice, batteryHealth, accessories, warranty, repairHistory, // Takes the newer fields out
    reasonForSelling, photoUrls, paymentPreferences, createdAt, ...old } = LISTING; // What is left is an old listing
  await allowed(set(ADMIN, "listings/old", old)); // This must be allowed
  await allowed(set(SELLER, "listings/old", { askingPrice: 20000 }, { merge: true })); // This must be allowed
  await allowed(set(SELLER, "listings/old", { status: "sold" }, { merge: true })); // This must be allowed
  await denied(set(SELLER, "listings/old", { createdAt: 1 }, { merge: true }), "adding a date"); // This must be refused
});

test("photos come from the app's storage, but an older listing keeps its own", async () => { // Test: photos come from the app's storage, but an older listing keeps its own
  const local = "http://10.0.2.2:9199/v0/b/b.appspot.com/o/listing_photos%2Fseller%2Fone%2F1.jpg?alt=media&token=a-b"; // A photo link of the local storage
  await allowed(post(SELLER, "listings/local", { ...LISTING, photoUrls: [local, local] })); // This must be allowed

  const photoUrls = ["https://example.com/old.jpg"]; // An old link to another site
  await allowed(set(ADMIN, "listings/old", { ...LISTING, photoUrls })); // This must be allowed
  await allowed(set(SELLER, "listings/old", { ...LISTING, photoUrls, askingPrice: 20000 })); // This must be allowed
  await denied(set(SELLER, "listings/old", { ...LISTING, photoUrls: [...photoUrls, PHOTO] })); // This must be refused
  await allowed(set(SELLER, "listings/old", { ...LISTING, photoUrls: [PHOTO] })); // This must be allowed
});

test("an older listing can only be changed by removing its phone number", async () => { // Test: an older listing can only be changed by removing its phone number
  await allowed(set(ADMIN, "listings/old", { ...LISTING, sellerPhone: "03001234567" })); // This must be allowed
  await denied(set(SELLER, "listings/old", { status: "sold" }, { merge: true })); // This must be refused
  await allowed(set(SELLER, "listings/old", { status: "sold" }, { merge: true, remove: ["sellerPhone"] })); // This must be allowed
});

test("a profile is private to its owner", async () => { // Test: a profile is private to its owner
  await allowed(set(SELLER, "users/seller", SIGNUP, { times: ["createdAt"] }), "signup"); // This must be allowed
  await allowed(get(SELLER, "users/seller")); // This must be allowed
  await allowed(set(SELLER, "users/seller", { ...PROFILE, city: "Karachi" }, { merge: true })); // This must be allowed

  await denied(get(BUYER, "users/seller")); // This must be refused
  await denied(call(BUYER, "GET", `${DOCS}/users`), "listing all users"); // This must be refused
  await denied(set(BUYER, "users/seller", PROFILE, { merge: true })); // This must be refused
  await denied(set(SELLER, "users/seller", { emailVerified: true }, { merge: true })); // This must be refused
  await denied(set(SELLER, "users/seller", { email: "other@example.com" }, { merge: true })); // This must be refused
});

test("signup cannot claim another email or a verified one", async () => { // Test: signup cannot claim another email or a verified one
  const times = ["createdAt"]; // The server sets this date
  await denied(set(SELLER, "users/seller", { ...SIGNUP, email: "boss@example.com" }, { times })); // This must be refused
  await denied(set(SELLER, "users/seller", { ...SIGNUP, emailVerified: true }, { times })); // This must be refused
  await allowed(set(SELLER, "users/seller", { ...SIGNUP, email: "Seller@Example.com" }, { times }), // This must be allowed
    "typed with capitals"); // The same email with capital letters
});

test("an interrupted signup can be finished later", async () => { // Test: an interrupted signup can be finished later
  await denied(set(SELLER, "users/seller", { fullName: "Test Seller" }, { merge: true })); // This must be refused
  await allowed(set(SELLER, "users/seller", PROFILE, { merge: true })); // This must be allowed
});

test("saved phones are private to their owner", async () => { // Test: saved phones are private to their owner
  const path = "users/buyer/savedListings/one"; // The place of a saved phone
  await allowed(set(BUYER, path, {}, { times: ["savedAt"] })); // This must be allowed
  await allowed(call(BUYER, "GET", `${DOCS}/users/buyer/savedListings`)); // This must be allowed
  await denied(call(SELLER, "GET", `${DOCS}/users/buyer/savedListings`)); // This must be refused
  await denied(set(SELLER, path, {}, { times: ["savedAt"] })); // This must be refused
  await denied(set(BUYER, path, { note: "x" }, { times: ["savedAt"] })); // This must be refused
  await allowed(remove(BUYER, path)); // This must be allowed
});

test("the AI limit and anything unknown are closed to the app", async () => { // Test: the AI limit and anything unknown are closed to the app
  await allowed(set(ADMIN, "aiUsage/buyer", { day: "2026-12-15", count: 20 })); // This must be allowed
  await denied(get(BUYER, "aiUsage/buyer")); // This must be refused
  await denied(set(BUYER, "aiUsage/buyer", { count: 0 }, { merge: true })); // This must be refused
  await denied(remove(BUYER, "aiUsage/buyer")); // This must be refused
  await denied(set(BUYER, "orders/one", { buyerId: "buyer" })); // This must be refused
});
