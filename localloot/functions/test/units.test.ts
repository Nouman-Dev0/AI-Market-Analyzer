import assert from "node:assert/strict";
import { test } from "node:test";

import { LISTING_FIELD_MASK, redactPersonal } from "../src/listing.js";
import { cleanPhoto, loadPhotos, MAX_PHOTO_BYTES, MAX_PHOTOS } from "../src/photos.js";
import { DAILY_LIMIT, nextUsage } from "../src/quota.js";

const JPEG = Buffer.from([0xff, 0xd8, 0xff, 0xda, 0x00, 0x02, 0x11, 0xff, 0xd9]);

test("private fields are not read from Firestore", () => {
  for (const field of ["sellerPhone", "sellerCity", "askingPrice", "originalPrice", "photoUrls", "reasonForSelling"]) {
    assert.ok(!LISTING_FIELD_MASK.includes(field), field);
  }
});

test("redacts contact details but keeps phone specs", () => {
  for (const text of [
    "03001234567", "0300 123 4567", "+92 300 1234567", "92-300-1234567", "300 1234567",
    "35202-1234567-1", "a.b@mail.com", "wa.me/923001234567",
  ]) {
    assert.equal(redactPersonal(text), "[removed]", text);
  }
  const specs = "8 GB RAM, 128 GB, 5000 mAh, 120 Hz, 2022 model, used 1.5 years, 91% battery";
  assert.equal(redactPersonal(specs), specs);
});

test("rejects damaged or unsupported images", () => {
  assert.ok(cleanPhoto(JPEG));
  assert.equal(cleanPhoto(JPEG.subarray(0, 7)), null);
  assert.equal(cleanPhoto(Buffer.from("GIF89a")), null);
  assert.equal(cleanPhoto(Buffer.alloc(0)), null);
});

test("limits photo count and size, and never downloads an oversized file", async () => {
  const file = (name: string, size: number) => ({
    name: `listing_photos/s/l/${name}`,
    metadata: { size },
    download: async (): Promise<[Buffer]> => {
      assert.ok(size <= MAX_PHOTO_BYTES, "oversized file was downloaded");
      return [JPEG];
    },
  });
  const load = (files: ReturnType<typeof file>[]) =>
    loadPhotos(() => ({ getFiles: async () => [files] }), "s", "l");

  const many = await load(Array.from({ length: MAX_PHOTOS + 1 }, (_, i) => file(`${i}.jpg`, 9)));
  assert.equal(many.photos.length, MAX_PHOTOS);
  assert.equal(many.status, "partial");

  const big = await load([file("big.jpg", MAX_PHOTO_BYTES + 1)]);
  assert.deepEqual(big, { photos: [], status: "unavailable" });
});

test("a seller id cannot change the Storage folder", async () => {
  const result = await loadPhotos(() => assert.fail("bucket was used"), "../receipts", "l");
  assert.equal(result.status, "unavailable");
});

test("daily quota counts up, stops at the limit and resets", () => {
  assert.deepEqual(nextUsage(undefined, "2026-01-01"), { day: "2026-01-01", count: 1 });
  assert.equal(nextUsage({ day: "2026-01-01", count: DAILY_LIMIT }, "2026-01-01"), null);
  assert.deepEqual(nextUsage({ day: "2026-01-01", count: DAILY_LIMIT }, "2026-01-02"), { day: "2026-01-02", count: 1 });
});
