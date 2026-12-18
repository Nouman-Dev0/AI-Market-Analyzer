/**
 * Loads listing photos from the project's own Storage bucket.
 *
 * The folder is built from server-side ids. The listing's photoUrls are client
 * written, so they are never read or fetched (that would allow SSRF).
 */
import { logger } from "firebase-functions"; // Imports logger from firebase-functions

export const MAX_PHOTOS = 6; // same as kMaxPhotos in the app
export const MAX_PHOTO_BYTES = 4 * 1024 * 1024; // One photo: at most 4 MB
// Base64 adds a third, which keeps the request under Gemini's 20 MB inline limit.
export const MAX_TOTAL_BYTES = 12 * 1024 * 1024; // All photos: at most 12 MB

export interface Photo { // The shape of photo
  mimeType: "image/jpeg" | "image/png"; // JPEG or PNG
  data: Buffer; // The content of the photo
}

export type ImageStatus = "analyzed" | "partial" | "unavailable"; // Names the type "image status"

/** The small part of a Cloud Storage bucket used here. */
export interface PhotoBucket { // The shape of photo bucket
  getFiles(query: { // Finds files in the storage
    prefix: string; // Files that start with this path
    maxResults: number; // Most files to return
    autoPaginate: boolean; // Whether to ask for more pages
  }): Promise<[PhotoFile[], ...unknown[]]>; // Returns the files
}

export interface PhotoFile { // The shape of photo file
  name: string; // The name of the file
  metadata: { size?: string | number }; // The size of the file
  download(): Promise<[Buffer]>; // Downloads the file
}

export async function loadPhotos( // Loads the photos of a listing
  getBucket: () => PhotoBucket, // Gives access to the storage
  sellerId: unknown, // The id of the seller
  listingId: string, // The id of the listing
): Promise<{ photos: Photo[]; status: ImageStatus }> { // Returns the photos and how it went
  const photos: Photo[] = []; // The photos; starts empty
  if (typeof sellerId !== "string" || !/^[A-Za-z0-9_-]{1,128}$/.test(sellerId)) { // When the seller's id looks wrong
    return { photos, status: "unavailable" }; // Returns no photos
  }

  let files: PhotoFile[]; // The files found
  try { // Try this; errors are handled below
    const prefix = `listing_photos/${sellerId}/${listingId}/`; // The folder of this listing
    const [found] = await getBucket().getFiles({ // Looks for the files
      prefix, // in this folder
      maxResults: MAX_PHOTOS + 1, // one extra shows whether any were left out
      autoPaginate: false, // Asks for one page only
    });
    files = found.filter((file) => file.name.startsWith(prefix) && !file.name.endsWith("/")); // Keeps files, not folders
  } catch (error) { // If anything goes wrong
    logger.warn("Listing photos could not be listed", { code: errorCode(error) }); // Writes the problem to the log
    return { photos, status: "unavailable" }; // Returns no photos
  }

  let total = 0; // The size of all photos so far
  for (const file of files.slice(0, MAX_PHOTOS)) { // Goes through the first photos
    const size = Number(file.metadata.size); // The size of this file
    if (!(size > 0 && size <= MAX_PHOTO_BYTES) || total + size > MAX_TOTAL_BYTES) continue; // Skips files that are too large
    try { // Try this; errors are handled below
      const [bytes] = await file.download(); // Downloads the photo
      if (bytes.length > MAX_PHOTO_BYTES || total + bytes.length > MAX_TOTAL_BYTES) continue; // Checks the real size too
      const photo = cleanPhoto(bytes); // Removes hidden data from the photo
      if (!photo) continue; // Skips it when it is not a photo
      total += bytes.length; // Adds its size
      photos.push(photo); // Keeps the photo
    } catch (error) { // If anything goes wrong
      logger.warn("A listing photo could not be downloaded", { code: errorCode(error) }); // Writes the problem to the log
    }
  }

  if (photos.length === 0) return { photos, status: "unavailable" }; // When no photo could be used
  return { photos, status: photos.length === files.length ? "analyzed" : "partial" }; // Says whether all photos could be used
}

export function errorCode(error: unknown): string { // A short code for the log
  const code = (error as { code?: unknown } | null)?.code; // Reads the code of the error
  return typeof code === "string" || typeof code === "number" ? String(code) : "unknown"; // Returns it as text, or "unknown"
}

/**
 * Identifies the image from its bytes (not its claimed type) and drops
 * metadata, because phone photos often carry GPS coordinates. Returns null for
 * anything that is not a well-formed JPEG or PNG.
 */
export function cleanPhoto(bytes: Buffer): Photo | null { // Checks a photo and removes hidden data
  if (bytes.length > 4 && bytes[0] === 0xff && bytes[1] === 0xd8) { // When it starts like a JPEG
    const data = stripJpeg(bytes); // Cleans the JPEG
    return data && { mimeType: "image/jpeg", data }; // Returns it, if that worked
  }
  if (bytes.subarray(0, 8).equals(PNG_SIGNATURE)) { // When it starts like a PNG
    const data = stripPng(bytes); // Cleans the PNG
    return data && { mimeType: "image/png", data }; // Returns it, if that worked
  }
  return null; // Returns nothing
}

function stripJpeg(bytes: Buffer): Buffer | null { // Removes hidden data from a JPEG
  const kept: Buffer[] = [bytes.subarray(0, 2)]; // Keeps the first two bytes
  let at = 2; // Continues after them
  while (at + 4 <= bytes.length) { // While there is another block
    if (bytes[at] !== 0xff) return null; // Stops when the file is damaged
    const marker = bytes[at + 1]; // The kind of block
    if (marker === 0xff) { // Skips filling bytes
      at++; // padding
      continue; // Skips to the next item
    }
    if (marker === 0xda) { // When the picture itself starts
      // Image data. Stop at its end: some phones append a second image or video.
      const end = bytes.indexOf(Buffer.from([0xff, 0xd9]), at); // Looks for the end of the picture
      if (end < 0) return null; // Stops when there is no end
      kept.push(bytes.subarray(at, end + 2)); // Keeps the picture
      return Buffer.concat(kept); // Joins the parts that were kept
    }
    const end = at + 2 + bytes.readUInt16BE(at + 2); // Where this block ends
    if (end < at + 4 || end > bytes.length) return null; // Stops when the size is wrong
    // APP1-APP15 and comments hold metadata; APP2 (colour profile) and APP14
    // (colour transform) are needed to decode the picture correctly.
    const isMetadata = // Whether the block holds hidden data
      (marker >= 0xe1 && marker <= 0xef && marker !== 0xe2 && marker !== 0xee) || marker === 0xfe; // Such as location, camera or comments
    if (!isMetadata) kept.push(bytes.subarray(at, end)); // Keeps only the other blocks
    at = end; // Continues with the next block
  }
  return null; // Returns nothing
}

const PNG_SIGNATURE = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]); // The bytes every PNG starts with
const PNG_CHUNKS = new Set(["IHDR", "PLTE", "IDAT", "IEND", "tRNS", "gAMA", "sRGB", "iCCP"]); // The only PNG blocks that are kept

function stripPng(bytes: Buffer): Buffer | null { // Removes hidden data from a PNG
  const kept: Buffer[] = [PNG_SIGNATURE]; // Keeps the first bytes
  let at = 8; // Continues after them
  while (at + 12 <= bytes.length) { // While there is another block
    const end = at + 12 + bytes.readUInt32BE(at); // Where this block ends
    if (end > bytes.length) return null; // Stops when the size is wrong
    const type = bytes.toString("latin1", at + 4, at + 8); // The name of the block
    if (PNG_CHUNKS.has(type)) kept.push(bytes.subarray(at, end)); // Keeps it when it is allowed
    if (type === "IEND") return Buffer.concat(kept); // Returns the result after the last block
    at = end; // Continues with the next block
  }
  return null; // Returns nothing
}
