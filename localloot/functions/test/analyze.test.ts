import assert from "node:assert/strict";
import { test } from "node:test";

import { analyzeListing, type AnalyzeDeps, type AnalyzeRequest } from "../src/analyze.js";
import type { PhotoBucket } from "../src/photos.js";

const LISTING_ID = "AbCdEf0123456789wxyz";

const LISTING = {
  sellerId: "seller1",
  sellerName: "Ayesha Khan",
  sellerCity: "Lahore",
  sellerPhone: "03001234567",
  brand: "Samsung",
  model: "Galaxy S21",
  storage: "128 GB",
  ptaStatus: "PTA approved",
  ageRange: "1 to 2 years",
  askingPrice: 87654,
  originalPrice: 198765,
  condition: "Good",
  knownDefects: "None",
  description:
    "Screen replaced once. Call Ayesha Khan on 0300-1234567 or ayesha@example.com, " +
    "https://evil.example/x IMEI 356938035643809. Final Rs. 85,000.",
  photoUrls: ["http://169.254.169.254/latest/meta-data", "https://evil.example/phone.jpg"],
  paymentPreferences: ["Easypaisa"],
  batteryHealth: 91,
  accessories: ["Box", "Charger"],
  reasonForSelling: "Moving abroad with family",
  receiptUrl: "https://example.com/receipt.jpg",
  status: "active",
};

const OUTPUT = {
  possibleMismatches: ["Known defects says none, but the description mentions a replaced screen."],
  unverifiedClaims: ["Battery health of 91 percent is the seller's claim."],
  suggestedChecks: ["Check the touch response across the whole screen."],
};

// A tiny but well-formed JPEG: SOI, EXIF segment, SOS with data, EOI.
const JPEG = Buffer.concat([
  Buffer.from([0xff, 0xd8, 0xff, 0xe1, 0x00, 0x09]),
  Buffer.from("GPSDATA"),
  Buffer.from([0xff, 0xda, 0x00, 0x02, 0x11, 0x22, 0xff, 0xd9]),
]);

function geminiReply(output: unknown, finishReason = "STOP"): Response {
  const text = typeof output === "string" ? output : JSON.stringify(output);
  return Response.json({ candidates: [{ finishReason, content: { parts: [{ text }] } }] });
}

function bucketOf(files: Record<string, Buffer>, prefixes: string[] = []): PhotoBucket {
  return {
    getFiles: async ({ prefix, maxResults }) => {
      prefixes.push(prefix);
      const found = Object.entries(files)
        .filter(([name]) => name.startsWith(prefix))
        .slice(0, maxResults)
        .map(([name, bytes]) => ({
          name,
          metadata: { size: String(bytes.length) },
          download: async (): Promise<[Buffer]> => [bytes],
        }));
      return [found];
    },
  };
}

interface Recorded {
  fetches: { url: string; init: RequestInit }[];
  quota: number;
}

function setup(overrides: Partial<AnalyzeDeps> = {}, reply: () => Response | Promise<Response> = () => geminiReply(OUTPUT)) {
  const recorded: Recorded = { fetches: [], quota: 0 };
  const deps: AnalyzeDeps = {
    loadListing: async (id) => (id === LISTING_ID ? LISTING : undefined),
    takeQuota: async () => {
      recorded.quota++;
      return true;
    },
    getBucket: () => bucketOf({}),
    getApiKey: () => "test-key",
    fetch: async (url, init) => {
      recorded.fetches.push({ url: String(url), init: init ?? {} });
      return reply();
    },
    ...overrides,
  };
  return { deps, recorded };
}

function request(data: unknown = { listingId: LISTING_ID }, emailVerified = true): AnalyzeRequest {
  return { auth: { uid: "buyer1", token: { email_verified: emailVerified } }, data };
}

async function assertFails(promise: Promise<unknown>, code: string, reason: string) {
  await assert.rejects(promise, (error: { code?: string; details?: unknown }) => {
    assert.equal(error.code, code);
    assert.deepEqual(error.details, { reason });
    return true;
  });
}

test("rejects signed-out and unverified callers before loading anything", async () => {
  const { deps, recorded } = setup({ loadListing: () => assert.fail("listing was loaded") });
  await assertFails(analyzeListing({ data: { listingId: LISTING_ID } }, deps), "unauthenticated", "signed-out");
  await assertFails(analyzeListing(request(undefined, false), deps), "permission-denied", "email-not-verified");
  assert.equal(recorded.fetches.length, 0);
});

test("rejects malformed requests before loading anything", async () => {
  const { deps } = setup({ loadListing: () => assert.fail("listing was loaded") });
  const bad = [
    null,
    "abc",
    [LISTING_ID],
    {},
    { listingId: 5 },
    { listingId: "" },
    { listingId: "a/b" },
    { listingId: ".." },
    { listingId: "__all__" },
    { listingId: "abc\n" },
    { listingId: "a".repeat(65) },
    { listingId: LISTING_ID, photoUrls: ["https://evil.example/x.jpg"] },
  ];
  for (const data of bad) {
    await assertFails(analyzeListing(request(data), deps), "invalid-argument", "invalid-listing-id");
  }
});

test("rejects missing and sold listings without calling Gemini", async () => {
  const { deps, recorded } = setup();
  await assertFails(analyzeListing(request({ listingId: "missing" }), deps), "not-found", "listing-not-found");
  deps.loadListing = async () => ({ ...LISTING, status: "sold" });
  await assertFails(analyzeListing(request(), deps), "failed-precondition", "listing-not-active");
  assert.equal(recorded.fetches.length, 0);
  assert.equal(recorded.quota, 0);
});

test("stops at the daily limit without calling Gemini", async () => {
  const { deps, recorded } = setup({ takeQuota: async () => false });
  await assertFails(analyzeListing(request(), deps), "resource-exhausted", "daily-limit");
  assert.equal(recorded.fetches.length, 0);
});

test("sends only allowlisted fields and only to Gemini", async () => {
  const prefixes: string[] = [];
  const { deps, recorded } = setup({ getBucket: () => bucketOf({}, prefixes) });
  const result = await analyzeListing(request(), deps);

  assert.equal(recorded.fetches.length, 1);
  const { url, init } = recorded.fetches[0];
  assert.equal(new URL(url).host, "generativelanguage.googleapis.com");
  assert.ok(!url.includes("test-key"));

  const body = String(init.body);
  for (const secret of [
    "Ayesha", "Khan", "1234567", "example.com", "evil.example", "169.254", "356938035643809",
    "Lahore", "seller1", "87654", "198765", "85,000", "Easypaisa", "Moving abroad", "receipt", "buyer1", "test-key",
  ]) {
    assert.ok(!body.includes(secret), `${secret} was sent to Gemini`);
  }
  for (const wanted of ["Samsung", "Galaxy S21", "128 GB", "PTA approved", "Screen replaced once", "91", "Charger"]) {
    assert.ok(body.includes(wanted), `${wanted} was not sent to Gemini`);
  }

  // Photos are looked up by server-side ids, never through photoUrls.
  assert.deepEqual(prefixes, [`listing_photos/seller1/${LISTING_ID}/`]);
  assert.deepEqual(result, {
    listingId: LISTING_ID,
    imageStatus: "unavailable",
    imagesAnalyzed: 0,
    photosShowPhone: false,
    visibleObservations: [],
    ...OUTPUT,
  });
});

test("sends photos from this listing's Storage folder, without metadata", async () => {
  const folder = `listing_photos/seller1/${LISTING_ID}/`;
  const bucket = bucketOf({
    [`${folder}1.jpg`]: JPEG,
    [`${folder}2.jpg`]: Buffer.from("<html>not a photo</html>"),
    [`listing_photos/seller1/another/1.jpg`]: JPEG,
    "receipts/1.jpg": JPEG,
  });
  const output = { ...OUTPUT, photosShowPhone: true, visibleObservations: ["The back glass shows a scratch."] };
  const { deps, recorded } = setup({ getBucket: () => bucket }, () => geminiReply(output));
  const result = await analyzeListing(request(), deps);

  assert.equal(result.imageStatus, "partial"); // the file that is not a photo was skipped
  assert.equal(result.imagesAnalyzed, 1);
  assert.equal(result.photosShowPhone, true);
  assert.deepEqual(result.visibleObservations, output.visibleObservations);
  const { contents } = JSON.parse(String(recorded.fetches[0].init.body));
  const images = contents[0].parts.filter((part: object) => "inlineData" in part);
  assert.equal(images.length, 1);
  assert.equal(images[0].inlineData.mimeType, "image/jpeg");
  assert.ok(!Buffer.from(images[0].inlineData.data, "base64").includes("GPSDATA"));
});

test("falls back to text when Storage fails, and says so", async () => {
  const { deps } = setup({
    getBucket: () => {
      throw new Error("no default bucket");
    },
  });
  assert.equal((await analyzeListing(request(), deps)).imageStatus, "unavailable");
});

test("reports a Gemini timeout", async () => {
  const { deps } = setup({
    timeoutMs: 20,
    fetch: (_url, init) =>
      new Promise((_resolve, reject) => {
        // Keeps the process alive: AbortSignal.timeout alone does not.
        const alive = setTimeout(() => reject(new Error("was not aborted")), 5000);
        init?.signal?.addEventListener("abort", () => {
          clearTimeout(alive);
          reject(init.signal?.reason);
        });
      }),
  });
  await assertFails(analyzeListing(request(), deps), "deadline-exceeded", "ai-timeout");
});

test("reports Gemini provider and network errors", async () => {
  for (const status of [400, 403, 429, 500, 503]) {
    const { deps } = setup({}, () => new Response("key=test-key", { status }));
    await assertFails(analyzeListing(request(), deps), "unavailable", "ai-unavailable");
  }
  const { deps } = setup({}, () => Promise.reject(new TypeError("fetch failed")));
  await assertFails(analyzeListing(request(), deps), "unavailable", "ai-unavailable");
});

test("rejects malformed Gemini output instead of returning it", async () => {
  const bad: Record<string, () => Response> = {
    "envelope is not JSON": () => new Response("oops"),
    "envelope is null": () => Response.json(null),
    blocked: () => Response.json({ promptFeedback: { blockReason: "SAFETY" } }),
    "no content": () => Response.json({ candidates: [{ finishReason: "STOP" }] }),
    "cut off": () => geminiReply(OUTPUT, "MAX_TOKENS"),
    "output is not JSON": () => geminiReply("Looks fine to me"),
    "output is a list": () => geminiReply([]),
    "missing list": () => geminiReply({ ...OUTPUT, suggestedChecks: undefined }),
    "wrong item type": () => geminiReply({ ...OUTPUT, suggestedChecks: [1] }),
    "too many items": () => geminiReply({ ...OUTPUT, suggestedChecks: Array(9).fill("Check it.") }),
    "item too long": () => geminiReply({ ...OUTPUT, suggestedChecks: ["x".repeat(301)] }),
    "everything empty": () => geminiReply({ possibleMismatches: [], unverifiedClaims: [], suggestedChecks: [] }),
    "extra field": () => geminiReply({ ...OUTPUT, verdict: "mustBuy" }),
    price: () => geminiReply({ ...OUTPUT, suggestedChecks: ["Offer Rs. 60,000."] }),
    verdict: () => geminiReply({ ...OUTPUT, suggestedChecks: ["This is a good deal."] }),
    "a photo answer without photos": () => geminiReply({ ...OUTPUT, photosShowPhone: true }),
    "visual claims without photos": () => geminiReply({ ...OUTPUT, visibleObservations: ["No scratches."] }),
  };
  for (const [name, reply] of Object.entries(bad)) {
    const { deps } = setup({}, reply);
    await assertFails(analyzeListing(request(), deps), "internal", "ai-invalid-response").catch((error) => {
      throw new Error(`case "${name}"`, { cause: error });
    });
  }
});

test("hides unexpected server errors", async () => {
  const { deps } = setup({ loadListing: () => Promise.reject(new Error("secret detail")) });
  await assertFails(analyzeListing(request(), deps), "internal", "server-error");
});
