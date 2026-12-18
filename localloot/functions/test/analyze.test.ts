import assert from "node:assert/strict"; // Imports assert from strict
import { test } from "node:test"; // Imports test from node:test

import { analyzeListing, type AnalyzeDeps, type AnalyzeRequest } from "../src/analyze.js"; // Imports analyzeListing, AnalyzeDeps, AnalyzeRequest from analyze.js
import type { PhotoBucket } from "../src/photos.js"; // Imports PhotoBucket from photos.js

const LISTING_ID = "AbCdEf0123456789wxyz"; // A made-up listing id

const LISTING = { // A listing with many private facts in it
  sellerId: "seller1", // The seller's user id: "seller1"
  sellerName: "Ayesha Khan", // The seller's name: "Ayesha Khan"
  sellerCity: "Lahore", // The seller's city: "Lahore"
  sellerPhone: "03001234567", // Seller phone: "03001234567"
  brand: "Samsung", // The phone brand: "Samsung"
  model: "Galaxy S21", // The phone model: "Galaxy S21"
  storage: "128 GB", // The storage size: "128 GB"
  ptaStatus: "PTA approved", // The PTA approval status: "PTA approved"
  ageRange: "1 to 2 years", // How old the phone is: "1 to 2 years"
  askingPrice: 87654, // The price the seller asks: 87654
  originalPrice: 198765, // The price when new: 198765
  condition: "Good", // The condition of the phone: "Good"
  knownDefects: "None", // The defects the seller lists: "None"
  description: // A description with personal details
    "Screen replaced once. Call Ayesha Khan on 0300-1234567 or ayesha@example.com, " + // A name, a phone number and an email
    "https://evil.example/x IMEI 356938035643809. Final Rs. 85,000.", // Text used by this test
  photoUrls: ["http://169.254.169.254/latest/meta-data", "https://evil.example/phone.jpg"], // Sets the photo links
  paymentPreferences: ["Easypaisa"], // Sets the accepted payment methods
  batteryHealth: 91, // The battery health in percent: 91
  accessories: ["Box", "Charger"], // Sets the included accessories
  reasonForSelling: "Moving abroad with family", // Why it is being sold: "Moving abroad with family"
  receiptUrl: "https://example.com/receipt.jpg", // The link to the payment receipt: "https://example.com/receipt.jpg"
  status: "active", // The current status: "active"
};

const OUTPUT = { // A good answer of Gemini
  possibleMismatches: ["Known defects says none, but the description mentions a replaced screen."], // Sets possible contradictions
  unverifiedClaims: ["Battery health of 91 percent is the seller's claim."], // Sets claims that cannot be confirmed
  suggestedChecks: ["Check the touch response across the whole screen."], // Sets things to check in person
};

// A tiny but well-formed JPEG: SOI, EXIF segment, SOS with data, EOI.
const JPEG = Buffer.concat([ // A tiny JPEG photo
  Buffer.from([0xff, 0xd8, 0xff, 0xe1, 0x00, 0x09]), // The start, and a block with hidden data
  Buffer.from("GPSDATA"), // The hidden data
  Buffer.from([0xff, 0xda, 0x00, 0x02, 0x11, 0x22, 0xff, 0xd9]), // The picture and the end
]);

function geminiReply(output: unknown, finishReason = "STOP"): Response { // Makes a Gemini answer
  const text = typeof output === "string" ? output : JSON.stringify(output); // The answer as text
  return Response.json({ candidates: [{ finishReason, content: { parts: [{ text }] } }] }); // Puts it in the form Gemini uses
}

function bucketOf(files: Record<string, Buffer>, prefixes: string[] = []): PhotoBucket { // Makes a fake photo storage
  return { // Returns this data
    getFiles: async ({ prefix, maxResults }) => { // Finds files like the real storage
      prefixes.push(prefix); // Remembers which folder was asked for
      const found = Object.entries(files) // Goes through the files
        .filter(([name]) => name.startsWith(prefix)) // Only files in this folder
        .slice(0, maxResults) // No more than the limit
        .map(([name, bytes]) => ({ // Describes each file
          name, // The name of the list
          metadata: { size: String(bytes.length) }, // The size of the file
          download: async (): Promise<[Buffer]> => [bytes], // Returns the content of the file
        }));
      return [found]; // Returns the files found
    },
  };
}

interface Recorded { // The shape of recorded
  fetches: { url: string; init: RequestInit }[]; // The requests that were sent
  quota: number; // How many reports were counted
}

function setup(overrides: Partial<AnalyzeDeps> = {}, reply: () => Response | Promise<Response> = () => geminiReply(OUTPUT)) { // Prepares the function with fake parts
  const recorded: Recorded = { fetches: [], quota: 0 }; // Remembers what was used
  const deps: AnalyzeDeps = { // The fake parts
    loadListing: async (id) => (id === LISTING_ID ? LISTING : undefined), // Knows only one listing
    takeQuota: async () => { // Counts a report
      recorded.quota++; // Remembers that it was counted
      return true; // Returns yes
    },
    getBucket: () => bucketOf({}), // Fake version of: get bucket
    getApiKey: () => "test-key", // Fake version of: get api key
    fetch: async (url, init) => { // A fake web client
      recorded.fetches.push({ url: String(url), init: init ?? {} }); // Remembers what was sent
      return reply(); // Returns the fake answer
    },
    ...overrides, // Parts that this test replaces
  };
  return { deps, recorded }; // Returns the parts and the notes
}

function request(data: unknown = { listingId: LISTING_ID }, emailVerified = true): AnalyzeRequest { // Makes a test request
  return { auth: { uid: "buyer1", token: { email_verified: emailVerified } }, data }; // A buyer with the given data
}

async function assertFails(promise: Promise<unknown>, code: string, reason: string) { // Checks that a request fails for the right reason
  await assert.rejects(promise, (error: { code?: string; details?: unknown }) => { // Checks that this fails
    assert.equal(error.code, code); // Checks that both values are the same
    assert.deepEqual(error.details, { reason }); // Checks that both values are the same
    return true; // Returns yes
  });
}

test("rejects signed-out and unverified callers before loading anything", async () => { // Test: rejects signed-out and unverified callers before loading anything
  const { deps, recorded } = setup({ loadListing: () => assert.fail("listing was loaded") }); // The listing must not be loaded at all
  await assertFails(analyzeListing({ data: { listingId: LISTING_ID } }, deps), "unauthenticated", "signed-out"); // Must fail with the reason: signed out
  await assertFails(analyzeListing(request(undefined, false), deps), "permission-denied", "email-not-verified"); // Must fail with the reason: email not verified
  assert.equal(recorded.fetches.length, 0); // Checks that both values are the same
});

test("rejects malformed requests before loading anything", async () => { // Test: rejects malformed requests before loading anything
  const { deps } = setup({ loadListing: () => assert.fail("listing was loaded") }); // The listing must not be loaded at all
  const bad = [ // Requests that must be refused
    null, // No data
    "abc", // Only a text
    [LISTING_ID], // A list
    {}, // No listing id
    { listingId: 5 }, // A number as the id
    { listingId: "" }, // An empty id
    { listingId: "a/b" }, // An id with a slash
    { listingId: ".." }, // An id made of dots
    { listingId: "__all__" }, // A name the database keeps for itself
    { listingId: "abc\n" }, // An id with a line break
    { listingId: "a".repeat(65) }, // An id that is too long
    { listingId: LISTING_ID, photoUrls: ["https://evil.example/x.jpg"] }, // An extra field
  ];
  for (const data of bad) { // Tries each of them
    await assertFails(analyzeListing(request(data), deps), "invalid-argument", "invalid-listing-id"); // Must fail with the reason: invalid listing id
  }
});

test("rejects missing and sold listings without calling Gemini", async () => { // Test: rejects missing and sold listings without calling Gemini
  const { deps, recorded } = setup(); // Normal fake parts
  await assertFails(analyzeListing(request({ listingId: "missing" }), deps), "not-found", "listing-not-found"); // Must fail with the reason: listing not found
  deps.loadListing = async () => ({ ...LISTING, status: "sold" }); // Now the phone is sold
  await assertFails(analyzeListing(request(), deps), "failed-precondition", "listing-not-active"); // Must fail with the reason: listing not active
  assert.equal(recorded.fetches.length, 0); // Checks that both values are the same
  assert.equal(recorded.quota, 0); // Checks that both values are the same
});

test("stops at the daily limit without calling Gemini", async () => { // Test: stops at the daily limit without calling Gemini
  const { deps, recorded } = setup({ takeQuota: async () => false }); // The daily limit is reached
  await assertFails(analyzeListing(request(), deps), "resource-exhausted", "daily-limit"); // Must fail with the reason: daily limit
  assert.equal(recorded.fetches.length, 0); // Checks that both values are the same
});

test("sends only allowlisted fields and only to Gemini", async () => { // Test: sends only allowlisted fields and only to Gemini
  const prefixes: string[] = []; // Remembers the folders asked for
  const { deps, recorded } = setup({ getBucket: () => bucketOf({}, prefixes) }); // A storage without photos
  const result = await analyzeListing(request(), deps); // Runs the function

  assert.equal(recorded.fetches.length, 1); // Checks that both values are the same
  const { url, init } = recorded.fetches[0]; // The request that was sent to Gemini
  assert.equal(new URL(url).host, "generativelanguage.googleapis.com"); // Checks that both values are the same
  assert.ok(!url.includes("test-key")); // Checks that this is true

  const body = String(init.body); // The data that was sent
  for (const secret of [ // None of these may be sent
    "Ayesha", "Khan", "1234567", "example.com", "evil.example", "169.254", "356938035643809", // Name, phone, email and phone serial number
    "Lahore", "seller1", "87654", "198765", "85,000", "Easypaisa", "Moving abroad", "receipt", "buyer1", "test-key", // City, ids, prices and reasons
  ]) { // End of the list
    assert.ok(!body.includes(secret), `${secret} was sent to Gemini`); // Checks that this is true
  }
  for (const wanted of ["Samsung", "Galaxy S21", "128 GB", "PTA approved", "Screen replaced once", "91", "Charger"]) { // These must be sent
    assert.ok(body.includes(wanted), `${wanted} was not sent to Gemini`); // Checks that this is true
  }

  // Photos are looked up by server-side ids, never through photoUrls.
  assert.deepEqual(prefixes, [`listing_photos/seller1/${LISTING_ID}/`]); // Checks that both values are the same
  assert.deepEqual(result, { // Checks that both values are the same
    listingId: LISTING_ID, // Sets the listing's id
    imageStatus: "unavailable", // Whether the photos could be checked: "unavailable"
    imagesAnalyzed: 0, // The number of photos checked: 0
    photosShowPhone: false, // Whether a photo shows a phone: no
    visibleObservations: [], // Sets what the photos show
    ...OUTPUT, // The answer of Gemini
  });
});

test("sends photos from this listing's Storage folder, without metadata", async () => { // Test: sends photos from this listing's Storage folder, without metadata
  const folder = `listing_photos/seller1/${LISTING_ID}/`; // The folder of this listing
  const bucket = bucketOf({ // A storage with four files
    [`${folder}1.jpg`]: JPEG, // A good photo
    [`${folder}2.jpg`]: Buffer.from("<html>not a photo</html>"), // A file that is not a photo
    [`listing_photos/seller1/another/1.jpg`]: JPEG, // A photo of another listing
    "receipts/1.jpg": JPEG, // A receipt, which must not be used
  });
  const output = { ...OUTPUT, photosShowPhone: true, visibleObservations: ["The back glass shows a scratch."] }; // An answer about photos
  const { deps, recorded } = setup({ getBucket: () => bucket }, () => geminiReply(output)); // Uses this storage and this answer
  const result = await analyzeListing(request(), deps); // Runs the function

  assert.equal(result.imageStatus, "partial"); // the file that is not a photo was skipped
  assert.equal(result.imagesAnalyzed, 1); // Checks that both values are the same
  assert.equal(result.photosShowPhone, true); // Checks that both values are the same
  assert.deepEqual(result.visibleObservations, output.visibleObservations); // Checks that both values are the same
  const { contents } = JSON.parse(String(recorded.fetches[0].init.body)); // Reads what was sent to Gemini
  const images = contents[0].parts.filter((part: object) => "inlineData" in part); // Keeps only the photos
  assert.equal(images.length, 1); // Checks that both values are the same
  assert.equal(images[0].inlineData.mimeType, "image/jpeg"); // Checks that both values are the same
  assert.ok(!Buffer.from(images[0].inlineData.data, "base64").includes("GPSDATA")); // Checks that this is true
});

test("falls back to text when Storage fails, and says so", async () => { // Test: falls back to text when Storage fails, and says so
  const { deps } = setup({ // Prepares fake parts
    getBucket: () => { // How the photos are reached
      throw new Error("no default bucket"); // The storage cannot be opened
    },
  });
  assert.equal((await analyzeListing(request(), deps)).imageStatus, "unavailable"); // Checks that both values are the same
});

test("reports a Gemini timeout", async () => { // Test: reports a Gemini timeout
  const { deps } = setup({ // Prepares fake parts
    timeoutMs: 20, // Waits only 20 milliseconds
    fetch: (_url, init) => // A Gemini that never answers
      new Promise((_resolve, reject) => { // Waits without an end
        // Keeps the process alive: AbortSignal.timeout alone does not.
        const alive = setTimeout(() => reject(new Error("was not aborted")), 5000); // Fails if it is not stopped in 5 seconds
        init?.signal?.addEventListener("abort", () => { // When the request is stopped
          clearTimeout(alive); // the safety timer is not needed
          reject(init.signal?.reason); // and the request ends
        });
      }),
  });
  await assertFails(analyzeListing(request(), deps), "deadline-exceeded", "ai-timeout"); // Must fail with the reason: ai timeout
});

test("reports Gemini provider and network errors", async () => { // Test: reports Gemini provider and network errors
  for (const status of [400, 403, 429, 500, 503]) { // Tries several error numbers
    const { deps } = setup({}, () => new Response("key=test-key", { status })); // Gemini answers with this error
    await assertFails(analyzeListing(request(), deps), "unavailable", "ai-unavailable"); // Must fail with the reason: ai unavailable
  }
  const { deps } = setup({}, () => Promise.reject(new TypeError("fetch failed"))); // There is no connection
  await assertFails(analyzeListing(request(), deps), "unavailable", "ai-unavailable"); // Must fail with the reason: ai unavailable
});

test("rejects malformed Gemini output instead of returning it", async () => { // Test: rejects malformed Gemini output instead of returning it
  const bad: Record<string, () => Response> = { // Answers that must not be accepted
    "envelope is not JSON": () => new Response("oops"), // Bad answer to test: envelope is not JSON
    "envelope is null": () => Response.json(null), // Bad answer to test: envelope is null
    blocked: () => Response.json({ promptFeedback: { blockReason: "SAFETY" } }), // Bad answer to test: blocked
    "no content": () => Response.json({ candidates: [{ finishReason: "STOP" }] }), // Bad answer to test: no content
    "cut off": () => geminiReply(OUTPUT, "MAX_TOKENS"), // Bad answer to test: cut off
    "output is not JSON": () => geminiReply("Looks fine to me"), // Bad answer to test: output is not JSON
    "output is a list": () => geminiReply([]), // Bad answer to test: output is a list
    "missing list": () => geminiReply({ ...OUTPUT, suggestedChecks: undefined }), // Bad answer to test: missing list
    "wrong item type": () => geminiReply({ ...OUTPUT, suggestedChecks: [1] }), // Bad answer to test: wrong item type
    "too many items": () => geminiReply({ ...OUTPUT, suggestedChecks: Array(9).fill("Check it.") }), // Bad answer to test: too many items
    "item too long": () => geminiReply({ ...OUTPUT, suggestedChecks: ["x".repeat(301)] }), // Bad answer to test: item too long
    "everything empty": () => geminiReply({ possibleMismatches: [], unverifiedClaims: [], suggestedChecks: [] }), // Bad answer to test: everything empty
    "extra field": () => geminiReply({ ...OUTPUT, verdict: "mustBuy" }), // Bad answer to test: extra field
    price: () => geminiReply({ ...OUTPUT, suggestedChecks: ["Offer Rs. 60,000."] }), // Bad answer to test: price
    verdict: () => geminiReply({ ...OUTPUT, suggestedChecks: ["This is a good deal."] }), // Bad answer to test: verdict
    "a photo answer without photos": () => geminiReply({ ...OUTPUT, photosShowPhone: true }), // Bad answer to test: a photo answer without photos
    "visual claims without photos": () => geminiReply({ ...OUTPUT, visibleObservations: ["No scratches."] }), // Bad answer to test: visual claims without photos
  };
  for (const [name, reply] of Object.entries(bad)) { // Tries every bad answer
    const { deps } = setup({}, reply); // Gemini gives this answer
    await assertFails(analyzeListing(request(), deps), "internal", "ai-invalid-response").catch((error) => { // Must fail with the reason: ai invalid response
      throw new Error(`case "${name}"`, { cause: error }); // Says which example went wrong
    });
  }
});

test("hides unexpected server errors", async () => { // Test: hides unexpected server errors
  const { deps } = setup({ loadListing: () => Promise.reject(new Error("secret detail")) }); // Loading fails with a private detail
  await assertFails(analyzeListing(request(), deps), "internal", "server-error"); // Must fail with the reason: server error
});
