/**
 * Uploads and deletes listing photos for people logged in with Firebase.
 *
 *   POST ?listingId=...   body: the photo      -> { "url": "https://..." }
 *   DELETE                body: { "paths": [] } -> { "deleted": 1 }
 *
 * Photos are stored at {sellerId}/{listingId}/{fileName}. The seller id comes
 * from the login and the file name from here, so nobody can write to or delete
 * from another seller's folder. Errors are { "reason": "..." }.
 */
import type { JWTVerifyGetKey } from "jose"; // Imports JWTVerifyGetKey from jose
import { answer, isId, type Login, readLogin, Refused } from "../_shared/login.ts"; // Imports answer, isId, Login, readLogin, Refused from login.ts
import { cleanPhoto } from "./photo.ts"; // Imports cleanPhoto from photo.ts

export const MAX_BYTES = 4 * 1024 * 1024; // same as kMaxPhotoBytes in the app
// An edit can hold 6 old and 6 new photos until the old ones are deleted.
export const MAX_PER_LISTING = 12; // Most photos in one listing
// Keeps one account from filling the storage.
export const MAX_LISTINGS = 50; // Most listings with photos for one person

/** The small part of a Supabase bucket used here. Every method throws on failure. */
export interface Bucket { // The shape of bucket
  /** How many files or folders are directly inside [folder], up to [limit]. */
  count(folder: string, limit: number): Promise<number>; // Must provide: count
  upload(path: string, bytes: Uint8Array<ArrayBuffer>, type: string): Promise<void>; // Must provide: upload
  remove(paths: string[]): Promise<number>; // Must provide: remove
  publicUrl(path: string): string; // Must provide: public URL
}

export function createHandler(projectId: string, keys: JWTVerifyGetKey, bucket: Bucket) { // Builds the function from its parts
  return (request: Request): Promise<Response> => // Runs for each request
    answer(async () => { // Always gives an answer
      if (request.method !== "POST" && request.method !== "DELETE") { // Only uploading and deleting are possible
        throw new Refused(405, "bad-request"); // Refuses the request: bad request (HTTP 405)
      }
      const login = await readLogin(request, projectId, keys); // Checks who sends the request
      return request.method === "POST" // Decides what to do
        ? await upload(request, login, bucket) // Uploads a photo
        : await remove(request, login, bucket); // or deletes photos
    });
}

async function upload(request: Request, { uid, emailVerified }: Login, bucket: Bucket) { // Saves one photo
  if (!emailVerified) throw new Refused(403, "email-not-verified"); // Refuses the request in this case: email not verified (HTTP 403)
  const listingId = new URL(request.url).searchParams.get("listingId"); // Reads the id of the listing from the address
  if (!isId(listingId)) throw new Refused(400, "bad-request"); // Refuses the request in this case: bad request (HTTP 400)

  if (Number(request.headers.get("content-length")) > MAX_BYTES) throw new Refused(413, "too-large"); // Refuses the request in this case: too large (HTTP 413)
  const bytes = new Uint8Array(await request.arrayBuffer()); // Reads the photo
  if (bytes.length > MAX_BYTES) throw new Refused(413, "too-large"); // Refuses the request in this case: too large (HTTP 413)
  const photo = cleanPhoto(bytes); // Removes hidden data from the photo
  if (!photo) throw new Refused(415, "not-a-photo"); // Refuses the request in this case: not a photo (HTTP 415)

  const folder = `${uid}/${listingId}`; // The person's own folder for this listing
  const inListing = await bucket.count(folder, MAX_PER_LISTING); // Counts the photos that are already there
  if (inListing >= MAX_PER_LISTING) throw new Refused(409, "too-many-photos"); // Refuses the request in this case: too many photos (HTTP 409)
  if (inListing === 0 && await bucket.count(uid, MAX_LISTINGS) >= MAX_LISTINGS) { // When a new listing would be one too many
    throw new Refused(409, "too-many-listings"); // Refuses the request: too many listings (HTTP 409)
  }

  // Starts with the time, so that name order is upload order.
  const name = `${Date.now()}_${crypto.randomUUID().slice(0, 8)}`; // A new name from the time and random letters
  const path = `${folder}/${name}.${photo.type === "image/png" ? "png" : "jpg"}`; // The full path of the new file
  await bucket.upload(path, photo.bytes, photo.type); // Saves the photo
  return { url: bucket.publicUrl(path) }; // Returns the link to the photo
}

async function remove(request: Request, { uid }: Login, bucket: Bucket) { // Deletes photos
  const body = await request.json().catch(() => null); // Reads the data that was sent
  const paths: unknown = body?.paths; // The files to delete
  if (!Array.isArray(paths) || paths.length < 1 || paths.length > MAX_PER_LISTING) { // It must be a list that is not too long
    throw new Refused(400, "bad-request"); // Refuses the request: bad request (HTTP 400)
  }
  for (const path of paths) { // Goes through the files
    const parts = typeof path === "string" ? path.split("/") : []; // Splits the path into its parts
    if (parts.length !== 3 || !isId(parts[1]) || !/^[\w-]+\.(jpg|png)$/.test(parts[2])) { // The path must have the right form
      throw new Refused(400, "bad-request"); // Refuses the request: bad request (HTTP 400)
    }
    if (parts[0] !== uid) throw new Refused(403, "not-yours"); // Refuses the request in this case: not yours (HTTP 403)
  }
  return { deleted: await bucket.remove(paths) }; // Deletes them and says how many
}
