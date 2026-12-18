/**
 * Loads a listing's photos from the app's own storage.
 *
 * photoUrls is written by the seller, so the addresses are never opened. Only
 * the file's place in the seller's own folder is taken from them.
 */
export const MAX_PHOTOS = 6; // same as kMaxPhotos in the app
// Base64 adds a third, which keeps the request under Gemini's 20 MB limit.
export const MAX_TOTAL_BYTES = 12 * 1024 * 1024;

export interface Photo {
  mimeType: "image/jpeg" | "image/png";
  data: Uint8Array;
}

export type ImageStatus = "analyzed" | "partial" | "unavailable";
/** Throws when the photo cannot be loaded. */
export type Download = (path: string) => Promise<Uint8Array>;

/** Throws when there are photos but none could be loaded: that is not the seller's fault. */
export async function loadPhotos(
  photoUrls: unknown,
  sellerId: unknown,
  download: Download,
): Promise<{ photos: Photo[]; status: ImageStatus }> {
  const urls = Array.isArray(photoUrls) ? photoUrls : [];
  const paths = urls.slice(0, MAX_PHOTOS).map((url) => photoPath(url, sellerId))
    .filter((path) => path !== null);

  const results = await Promise.allSettled(paths.map(download));
  const photos: Photo[] = [];
  let total = 0;
  for (const [i, result] of results.entries()) {
    if (result.status === "rejected") {
      console.warn("A listing photo could not be loaded", result.reason);
      continue;
    }
    if (total + result.value.length > MAX_TOTAL_BYTES) continue;
    total += result.value.length;
    // The listing-photos function chose the ending from the photo itself.
    const mimeType = paths[i].endsWith(".png") ? "image/png" : "image/jpeg";
    photos.push({ mimeType, data: result.value });
  }

  if (paths.length > 0 && photos.length === 0) throw new Error("No listing photo could be loaded");
  if (photos.length === 0) return { photos, status: "unavailable" };
  return { photos, status: photos.length === urls.length ? "analyzed" : "partial" };
}

/** {sellerId}/{listingId}/{fileName}, or null for a photo kept anywhere else. */
export function photoPath(url: unknown, sellerId: unknown): string | null {
  if (typeof url !== "string") return null;
  const match = url.match(
    /^https:\/\/[a-z0-9]+\.supabase\.co\/storage\/v1\/object\/public\/listing-photos\/([\w-]+)\/([\w-]+\/[\w-]+\.(?:jpg|png))$/,
  );
  return match && match[1] === sellerId ? `${match[1]}/${match[2]}` : null;
}
