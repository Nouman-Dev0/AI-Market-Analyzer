import { loadListing } from "../_shared/firestore.ts"; // Imports loadListing from firestore.ts
import { adminClient, FIREBASE_PROJECT, firebaseKeys, PHOTO_BUCKET } from "../_shared/project.ts"; // Imports adminClient, FIREBASE_PROJECT, firebaseKeys, PHOTO_BUCKET from project.ts
import { createHandler } from "./handler.ts"; // Imports createHandler from handler.ts
import { LISTING_FIELD_MASK } from "./listing.ts"; // Imports LISTING_FIELD_MASK from listing.ts

const supabase = adminClient(); // Connects to Supabase as the server

Deno.serve(createHandler({ // Starts the function
  projectId: FIREBASE_PROJECT, // The project id
  keys: firebaseKeys, // Google's public keys
  loadListing: (id, token) => loadListing(FIREBASE_PROJECT, id, LISTING_FIELD_MASK, token), // How a listing is loaded
  async takeUse(uid) { // Counts one report
    const { data, error } = await supabase.rpc("take_ai_use", { p_uid: uid }); // Asks the database to count it
    if (error) throw error; // Stops if the database reported an error
    return data; // Returns whether it was allowed
  },
  async returnUse(uid) { // Gives one report back
    const { error } = await supabase.rpc("return_ai_use", { p_uid: uid }); // Asks the database to take one off
    if (error) throw error; // Stops if the database reported an error
  },
  async download(path) { // Downloads a photo
    const { data, error } = await supabase.storage.from(PHOTO_BUCKET).download(path); // Gets it from the photo storage
    if (error) throw error; // Stops if the database reported an error
    return new Uint8Array(await data.arrayBuffer()); // Returns its content
  },
  geminiKey() { // Finds the Gemini key
    const key = Deno.env.get("GEMINI_API_KEY")?.trim(); // Reads it from the secrets
    if (!key) throw new Error("The GEMINI_API_KEY secret is not set. See supabase/README.md"); // Says what to do when it is missing
    return key; // Returns the key
  },
}));
