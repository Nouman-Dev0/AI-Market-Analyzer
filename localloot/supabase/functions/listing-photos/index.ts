import { adminClient, FIREBASE_PROJECT, firebaseKeys, PHOTO_BUCKET } from "../_shared/project.ts";
import { createHandler } from "./handler.ts";

const photos = adminClient().storage.from(PHOTO_BUCKET);

Deno.serve(createHandler(FIREBASE_PROJECT, firebaseKeys, {
  async count(folder, limit) {
    const { data, error } = await photos.list(folder, { limit });
    if (error) throw error;
    return data.length;
  },
  async upload(path, bytes, contentType) {
    const { error } = await photos.upload(path, bytes, { contentType, cacheControl: "86400" });
    if (error) throw error;
  },
  async remove(paths) {
    const { data, error } = await photos.remove(paths);
    if (error) throw error;
    return data.length;
  },
  publicUrl: (path) => photos.getPublicUrl(path).data.publicUrl,
}));
