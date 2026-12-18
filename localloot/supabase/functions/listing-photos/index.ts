import { adminClient, FIREBASE_PROJECT, firebaseKeys, PHOTO_BUCKET } from "../_shared/project.ts"; // Imports adminClient, FIREBASE_PROJECT, firebaseKeys, PHOTO_BUCKET from project.ts
import { createHandler } from "./handler.ts"; // Imports createHandler from handler.ts

const photos = adminClient().storage.from(PHOTO_BUCKET); // The photo storage

Deno.serve(createHandler(FIREBASE_PROJECT, firebaseKeys, { // Starts the function
  async count(folder, limit) { // Counts the files in a folder
    const { data, error } = await photos.list(folder, { limit }); // Gets the list of files
    if (error) throw error; // Stops if the database reported an error
    return data.length; // Returns how many there are
  },
  async upload(path, bytes, contentType) { // Saves a photo
    const { error } = await photos.upload(path, bytes, { contentType, cacheControl: "86400" }); // Uploads it; phones keep a copy for a day
    if (error) throw error; // Stops if the database reported an error
  },
  async remove(paths) { // Deletes photos
    const { data, error } = await photos.remove(paths); // Asks the storage to delete them
    if (error) throw error; // Stops if the database reported an error
    return data.length; // Returns how many there are
  },
  publicUrl: (path) => photos.getPublicUrl(path).data.publicUrl, // How the link to a photo is made
}));
