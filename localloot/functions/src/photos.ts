/**
 * Loads listing photos from the project's own Storage bucket.
 *
 * The folder is built from server-side ids. The listing's photoUrls are client
 * written, so they are never read or fetched (that would allow SSRF).
 */
import { logger } from "firebase-functions";

export const MAX_PHOTOS = 6; // same as kMaxPhotos in the app
export const MAX_PHOTO_BYTES = 4 * 1024 * 1024;
// Base64 adds a third, which keeps the request under Gemini's 20 MB inline limit.
export const MAX_TOTAL_BYTES = 12 * 1024 * 1024;

export interface Photo {
  mimeType: "image/jpeg" | "image/png";
  data: Buffer;
}

export type ImageStatus = "analyzed" | "partial" | "unavailable";

/** The small part of a Cloud Storage bucket used here. */
export interface PhotoBucket {
  getFiles(query: {
    prefix: string;
    maxResults: number;
    autoPaginate: boolean;
  }): Promise<[PhotoFile[], ...unknown[]]>;
}

export interface PhotoFile {
  name: string;
  metadata: { size?: string | number };
  download(): Promise<[Buffer]>;
}

export async function loadPhotos(
  getBucket: () => PhotoBucket,
  sellerId: unknown,
  listingId: string,
): Promise<{ photos: Photo[]; status: ImageStatus }> {
  const photos: Photo[] = [];
  if (typeof sellerId !== "string" || !/^[A-Za-z0-9_-]{1,128}$/.test(sellerId)) {
    return { photos, status: "unavailable" };
  }

  let files: PhotoFile[];
  try {
    const prefix = `listing_photos/${sellerId}/${listingId}/`;
    const [found] = await getBucket().getFiles({
      prefix,
      maxResults: MAX_PHOTOS + 1, // one extra shows whether any were left out
      autoPaginate: false,
    });
    files = found.filter((file) => file.name.startsWith(prefix) && !file.name.endsWith("/"));
  } catch (error) {
    logger.warn("Listing photos could not be listed", { code: errorCode(error) });
    return { photos, status: "unavailable" };
  }

  let total = 0;
  for (const file of files.slice(0, MAX_PHOTOS)) {
    const size = Number(file.metadata.size);
    if (!(size > 0 && size <= MAX_PHOTO_BYTES) || total + size > MAX_TOTAL_BYTES) continue;
    try {
      const [bytes] = await file.download();
      if (bytes.length > MAX_PHOTO_BYTES || total + bytes.length > MAX_TOTAL_BYTES) continue;
      const photo = cleanPhoto(bytes);
      if (!photo) continue;
      total += bytes.length;
      photos.push(photo);
    } catch (error) {
      logger.warn("A listing photo could not be downloaded", { code: errorCode(error) });
    }
  }

  if (photos.length === 0) return { photos, status: "unavailable" };
  return { photos, status: photos.length === files.length ? "analyzed" : "partial" };
}

export function errorCode(error: unknown): string {
  const code = (error as { code?: unknown } | null)?.code;
  return typeof code === "string" || typeof code === "number" ? String(code) : "unknown";
}

/**
 * Identifies the image from its bytes (not its claimed type) and drops
 * metadata, because phone photos often carry GPS coordinates. Returns null for
 * anything that is not a well-formed JPEG or PNG.
 */
export function cleanPhoto(bytes: Buffer): Photo | null {
  if (bytes.length > 4 && bytes[0] === 0xff && bytes[1] === 0xd8) {
    const data = stripJpeg(bytes);
    return data && { mimeType: "image/jpeg", data };
  }
  if (bytes.subarray(0, 8).equals(PNG_SIGNATURE)) {
    const data = stripPng(bytes);
    return data && { mimeType: "image/png", data };
  }
  return null;
}

function stripJpeg(bytes: Buffer): Buffer | null {
  const kept: Buffer[] = [bytes.subarray(0, 2)];
  let at = 2;
  while (at + 4 <= bytes.length) {
    if (bytes[at] !== 0xff) return null;
    const marker = bytes[at + 1];
    if (marker === 0xff) {
      at++; // padding
      continue;
    }
    if (marker === 0xda) {
      // Image data. Stop at its end: some phones append a second image or video.
      const end = bytes.indexOf(Buffer.from([0xff, 0xd9]), at);
      if (end < 0) return null;
      kept.push(bytes.subarray(at, end + 2));
      return Buffer.concat(kept);
    }
    const end = at + 2 + bytes.readUInt16BE(at + 2);
    if (end < at + 4 || end > bytes.length) return null;
    // APP1-APP15 and comments hold metadata; APP2 (colour profile) and APP14
    // (colour transform) are needed to decode the picture correctly.
    const isMetadata =
      (marker >= 0xe1 && marker <= 0xef && marker !== 0xe2 && marker !== 0xee) || marker === 0xfe;
    if (!isMetadata) kept.push(bytes.subarray(at, end));
    at = end;
  }
  return null;
}

const PNG_SIGNATURE = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
const PNG_CHUNKS = new Set(["IHDR", "PLTE", "IDAT", "IEND", "tRNS", "gAMA", "sRGB", "iCCP"]);

function stripPng(bytes: Buffer): Buffer | null {
  const kept: Buffer[] = [PNG_SIGNATURE];
  let at = 8;
  while (at + 12 <= bytes.length) {
    const end = at + 12 + bytes.readUInt32BE(at);
    if (end > bytes.length) return null;
    const type = bytes.toString("latin1", at + 4, at + 8);
    if (PNG_CHUNKS.has(type)) kept.push(bytes.subarray(at, end));
    if (type === "IEND") return Buffer.concat(kept);
    at = end;
  }
  return null;
}
