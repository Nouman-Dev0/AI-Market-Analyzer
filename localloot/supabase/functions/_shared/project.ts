import { createClient } from "@supabase/supabase-js"; // Imports createClient from supabase-js
import { createRemoteJWKSet } from "jose"; // Imports createRemoteJWKSet from jose

export const FIREBASE_PROJECT = "localloot-f9c4d"; // The Firebase project of the app
export const PHOTO_BUCKET = "listing-photos"; // The storage folder for photos

/** Google's public keys for Firebase logins. Cached and refreshed by jose. */
export const firebaseKeys = createRemoteJWKSet( // Google's public keys, to check logins
  new URL("https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com"), // Where those keys are published
);

/** Full access to the Supabase project. Never send anything from it unchecked. */
export function adminClient() { // Connects to Supabase as the server
  return createClient(Deno.env.get("SUPABASE_URL")!, secretKey(), { // Uses the address and the secret key
    auth: { persistSession: false, autoRefreshToken: false }, // No login is kept
  });
}

/** Supabase provides these. Older projects only have the service role key. */
function secretKey(): string { // Finds the secret key
  const keys = JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}"); // The new kind of keys
  const key = keys.default ?? Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"); // Uses the new key, or the old one
  if (!key) throw new Error("This project has no secret key"); // Stops when there is none
  return key; // Returns the key
}
