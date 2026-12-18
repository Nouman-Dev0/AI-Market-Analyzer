import assert from "node:assert/strict"; // Imports assert from strict
import { test } from "node:test"; // Imports test from node:test

import { LISTING_FIELD_MASK, redactPersonal } from "../src/listing.js"; // Imports LISTING_FIELD_MASK, redactPersonal from listing.js
import { cleanPhoto, loadPhotos, MAX_PHOTO_BYTES, MAX_PHOTOS } from "../src/photos.js"; // Imports cleanPhoto, loadPhotos, MAX_PHOTO_BYTES, MAX_PHOTOS from photos.js
import { DAILY_LIMIT, nextUsage } from "../src/quota.js"; // Imports DAILY_LIMIT, nextUsage from quota.js

const JPEG = Buffer.from([0xff, 0xd8, 0xff, 0xda, 0x00, 0x02, 0x11, 0xff, 0xd9]); // A tiny JPEG photo

test("private fields are not read from Firestore", () => { // Test: private fields are not read from Firestore
  for (const field of ["sellerPhone", "sellerCity", "askingPrice", "originalPrice", "photoUrls", "reasonForSelling"]) { // None of these fields may be read
    assert.ok(!LISTING_FIELD_MASK.includes(field), field); // Checks that this is true
  }
});

test("redacts contact details but keeps phone specs", () => { // Test: redacts contact details but keeps phone specs
  for (const text of [ // Tries personal details
    "03001234567", "0300 123 4567", "+92 300 1234567", "92-300-1234567", "300 1234567", // Phone numbers in different forms
    "35202-1234567-1", "a.b@mail.com", "wa.me/923001234567", // An ID number, an email and a link
  ]) { // End of the list
    assert.equal(redactPersonal(text), "[removed]", text); // Checks that both values are the same
  }
  const specs = "8 GB RAM, 128 GB, 5000 mAh, 120 Hz, 2022 model, used 1.5 years, 91% battery"; // Facts about a phone that must stay
  assert.equal(redactPersonal(specs), specs); // Checks that both values are the same
});

test("rejects damaged or unsupported images", () => { // Test: rejects damaged or unsupported images
  assert.ok(cleanPhoto(JPEG)); // Checks that this is true
  assert.equal(cleanPhoto(JPEG.subarray(0, 7)), null); // Checks that both values are the same
  assert.equal(cleanPhoto(Buffer.from("GIF89a")), null); // Checks that both values are the same
  assert.equal(cleanPhoto(Buffer.alloc(0)), null); // Checks that both values are the same
});

test("limits photo count and size, and never downloads an oversized file", async () => { // Test: limits photo count and size, and never downloads an oversized file
  const file = (name: string, size: number) => ({ // Makes a fake photo file
    name: `listing_photos/s/l/${name}`, // The name of the file
    metadata: { size }, // The size of the file
    download: async (): Promise<[Buffer]> => { // Returns the content of the file
      assert.ok(size <= MAX_PHOTO_BYTES, "oversized file was downloaded"); // Checks that this is true
      return [JPEG]; // A small photo
    },
  });
  const load = (files: ReturnType<typeof file>[]) => // Loads these files as photos
    loadPhotos(() => ({ getFiles: async () => [files] }), "s", "l"); // from a fake storage

  const many = await load(Array.from({ length: MAX_PHOTOS + 1 }, (_, i) => file(`${i}.jpg`, 9))); // One photo more than allowed
  assert.equal(many.photos.length, MAX_PHOTOS); // Checks that both values are the same
  assert.equal(many.status, "partial"); // Checks that both values are the same

  const big = await load([file("big.jpg", MAX_PHOTO_BYTES + 1)]); // A photo that is too large
  assert.deepEqual(big, { photos: [], status: "unavailable" }); // Checks that both values are the same
});

test("a seller id cannot change the Storage folder", async () => { // Test: a seller id cannot change the Storage folder
  const result = await loadPhotos(() => assert.fail("bucket was used"), "../receipts", "l"); // A seller id that looks wrong
  assert.equal(result.status, "unavailable"); // Checks that both values are the same
});

test("daily quota counts up, stops at the limit and resets", () => { // Test: daily quota counts up, stops at the limit and resets
  assert.deepEqual(nextUsage(undefined, "2026-01-01"), { day: "2026-01-01", count: 1 }); // Checks that both values are the same
  assert.equal(nextUsage({ day: "2026-01-01", count: DAILY_LIMIT }, "2026-01-01"), null); // Checks that both values are the same
  assert.deepEqual(nextUsage({ day: "2026-01-01", count: DAILY_LIMIT }, "2026-01-02"), { day: "2026-01-02", count: 1 }); // Checks that both values are the same
});
