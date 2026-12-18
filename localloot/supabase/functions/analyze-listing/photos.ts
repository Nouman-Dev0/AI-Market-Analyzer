/**
 * Loads a listing's photos from the app's own storage.
 *
 * photoUrls is written by the seller, so the addresses are never opened. Only
 * the file's place in the seller's own folder is taken from them.
 */
export const MAX_PHOTOS = 6; // same as kMaxPhotos in the app
// Base64 adds a third, which keeps the request under Gemini's 20 MB limit.
export const MAX_TOTAL_BYTES = 12 * 1024 * 1024; // All photos: at most 12 MB

export interface Photo { // The shape of photo
  mimeType: "image/jpeg" | "image/png"; // JPEG or PNG
  data: Uint8Array; // The content of the photo
}

export type ImageStatus = "analyzed" | "partial" | "unavailable"; // Names the type "image status"
/** Throws when the photo cannot be loaded. */
export type Download = (path: string) => Promise<Uint8Array>; // Names the type "download"

/** Throws when there are photos but none could be loaded: that is not the seller's fault. */
export async function loadPhotos( // Loads the photos of a listing
  photoUrls: unknown, // The links to the photos
  sellerId: unknown, // The id of the seller
  download: Download, // The download
): Promise<{ photos: Photo[]; status: ImageStatus }> { // Returns the photos and how it went
  const urls = Array.isArray(photoUrls) ? photoUrls : []; // The photo links, if there are any
  const paths = urls.slice(0, MAX_PHOTOS).map((url) => photoPath(url, sellerId)) // Turns the first links into storage paths
    .filter((path) => path !== null); // Leaves out links that are not allowed

  const results = await Promise.allSettled(paths.map(download)); // Downloads all photos at the same time
  const photos: Photo[] = []; // The photos; starts empty
  let total = 0; // The size of all photos so far
  for (const [i, result] of results.entries()) { // Goes through the results
    if (result.status === "rejected") { // When a photo could not be loaded
      console.warn("A listing photo could not be loaded", result.reason); // Writes it to the log
      continue; // Skips to the next item
    }
    if (total + result.value.length > MAX_TOTAL_BYTES) continue; // Skips photos that make it too large
    total += result.value.length; // Adds its size
    // The listing-photos function chose the ending from the photo itself.
    const mimeType = paths[i].endsWith(".png") ? "image/png" : "image/jpeg"; // JPEG or PNG, from the file name
    photos.push({ mimeType, data: result.value }); // Keeps the photo
  }

  if (paths.length > 0 && photos.length === 0) throw new Error("No listing photo could be loaded"); // Stops when every photo failed
  if (photos.length === 0) return { photos, status: "unavailable" }; // When no photo could be used
  return { photos, status: photos.length === urls.length ? "analyzed" : "partial" }; // Says whether all photos could be used
}

/** {sellerId}/{listingId}/{fileName}, or null for a photo kept anywhere else. */
export function photoPath(url: unknown, sellerId: unknown): string | null { // Turns a photo link into a storage path
  if (typeof url !== "string") return null; // Only text can be a link
  const match = url.match( // Compares the link with the pattern
    /^https:\/\/[a-z0-9]+\.supabase\.co\/storage\/v1\/object\/public\/listing-photos\/([\w-]+)\/([\w-]+\/[\w-]+\.(?:jpg|png))$/, // A photo in the app's Supabase storage
  );
  return match && match[1] === sellerId ? `${match[1]}/${match[2]}` : null; // Only photos of the seller are allowed
}
