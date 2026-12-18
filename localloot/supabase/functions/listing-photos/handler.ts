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
import type { JWTVerifyGetKey } from "jose";
import { answer, isId, type Login, readLogin, Refused } from "../_shared/login.ts";
import { cleanPhoto } from "./photo.ts";

export const MAX_BYTES = 4 * 1024 * 1024; // same as kMaxPhotoBytes in the app
// An edit can hold 6 old and 6 new photos until the old ones are deleted.
export const MAX_PER_LISTING = 12;
// Keeps one account from filling the storage.
export const MAX_LISTINGS = 50;

/** The small part of a Supabase bucket used here. Every method throws on failure. */
export interface Bucket {
  /** How many files or folders are directly inside [folder], up to [limit]. */
  count(folder: string, limit: number): Promise<number>;
  upload(path: string, bytes: Uint8Array<ArrayBuffer>, type: string): Promise<void>;
  remove(paths: string[]): Promise<number>;
  publicUrl(path: string): string;
}

export function createHandler(projectId: string, keys: JWTVerifyGetKey, bucket: Bucket) {
  return (request: Request): Promise<Response> =>
    answer(async () => {
      if (request.method !== "POST" && request.method !== "DELETE") {
        throw new Refused(405, "bad-request");
      }
      const login = await readLogin(request, projectId, keys);
      return request.method === "POST"
        ? await upload(request, login, bucket)
        : await remove(request, login, bucket);
    });
}

async function upload(request: Request, { uid, emailVerified }: Login, bucket: Bucket) {
  if (!emailVerified) throw new Refused(403, "email-not-verified");
  const listingId = new URL(request.url).searchParams.get("listingId");
  if (!isId(listingId)) throw new Refused(400, "bad-request");

  if (Number(request.headers.get("content-length")) > MAX_BYTES) throw new Refused(413, "too-large");
  const bytes = new Uint8Array(await request.arrayBuffer());
  if (bytes.length > MAX_BYTES) throw new Refused(413, "too-large");
  const photo = cleanPhoto(bytes);
  if (!photo) throw new Refused(415, "not-a-photo");

  const folder = `${uid}/${listingId}`;
  const inListing = await bucket.count(folder, MAX_PER_LISTING);
  if (inListing >= MAX_PER_LISTING) throw new Refused(409, "too-many-photos");
  if (inListing === 0 && await bucket.count(uid, MAX_LISTINGS) >= MAX_LISTINGS) {
    throw new Refused(409, "too-many-listings");
  }

  // Starts with the time, so that name order is upload order.
  const name = `${Date.now()}_${crypto.randomUUID().slice(0, 8)}`;
  const path = `${folder}/${name}.${photo.type === "image/png" ? "png" : "jpg"}`;
  await bucket.upload(path, photo.bytes, photo.type);
  return { url: bucket.publicUrl(path) };
}

async function remove(request: Request, { uid }: Login, bucket: Bucket) {
  const body = await request.json().catch(() => null);
  const paths: unknown = body?.paths;
  if (!Array.isArray(paths) || paths.length < 1 || paths.length > MAX_PER_LISTING) {
    throw new Refused(400, "bad-request");
  }
  for (const path of paths) {
    const parts = typeof path === "string" ? path.split("/") : [];
    if (parts.length !== 3 || !isId(parts[1]) || !/^[\w-]+\.(jpg|png)$/.test(parts[2])) {
      throw new Refused(400, "bad-request");
    }
    if (parts[0] !== uid) throw new Refused(403, "not-yours");
  }
  return { deleted: await bucket.remove(paths) };
}
