import { createClient } from "@supabase/supabase-js";
import { createRemoteJWKSet } from "jose";

export const FIREBASE_PROJECT = "localloot-f9c4d";
export const PHOTO_BUCKET = "listing-photos";

/** Google's public keys for Firebase logins. Cached and refreshed by jose. */
export const firebaseKeys = createRemoteJWKSet(
  new URL("https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com"),
);

/** Full access to the Supabase project. Never send anything from it unchecked. */
export function adminClient() {
  return createClient(Deno.env.get("SUPABASE_URL")!, secretKey(), {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}

/** Supabase provides these. Older projects only have the service role key. */
function secretKey(): string {
  const keys = JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}");
  const key = keys.default ?? Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!key) throw new Error("This project has no secret key");
  return key;
}
