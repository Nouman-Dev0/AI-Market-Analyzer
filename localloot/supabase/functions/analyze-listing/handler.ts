/**
 * AI observations about one listing, for people logged in with Firebase.
 *
 *   POST { "listingId": "..." }
 *
 * It never returns a price or verdict: the app decides those with fixed rules.
 */
import type { JWTVerifyGetKey } from "jose"; // Imports JWTVerifyGetKey from jose
import { answer, type Login, readLogin, Refused } from "../_shared/login.ts"; // Imports answer, Login, readLogin, Refused from login.ts
import { askGemini, GeminiError, type GeminiFailure } from "./gemini.ts"; // Imports askGemini, GeminiError, GeminiFailure from gemini.ts
import { buildGeminiInput, isEligible, isListingId, type ListingData } from "./listing.ts"; // Imports buildGeminiInput, isEligible, isListingId, ListingData from listing.ts
import { type Download, loadPhotos } from "./photos.ts"; // Imports Download, loadPhotos from photos.ts

export interface Deps { // The shape of deps
  projectId: string; // The project id
  keys: JWTVerifyGetKey; // Google's public keys
  loadListing(id: string, token: string): Promise<ListingData | undefined>; // Must load a listing
  /** Counts one use. See migrations/ for the limits. */
  takeUse(uid: string): Promise<"ok" | "user-limit" | "total-limit">; // Must count one report
  /** Gives the use back when the person got nothing for it. */
  returnUse(uid: string): Promise<void>; // Must give one report back
  download: Download; // Must download a photo
  geminiKey(): string; // Must give the Gemini key
  fetch?: typeof fetch; // The web client (optional)
  timeoutMs?: number; // How long to wait (optional)
}

const GEMINI_FAILURES: Record<GeminiFailure, [number, string]> = { // What to answer for each Gemini problem
  timeout: [504, "ai-timeout"], // Gemini was too slow
  provider: [503, "ai-unavailable"], // Gemini could not be reached
  "invalid-response": [502, "ai-invalid-response"], // Gemini gave an answer that cannot be used
};

export function createHandler(deps: Deps) { // Builds the function from its parts
  return (request: Request): Promise<Response> => // Runs for each request
    answer(async () => { // Always gives an answer
      if (request.method !== "POST") throw new Refused(405, "bad-request"); // Refuses the request in this case: bad request (HTTP 405)
      const login = await readLogin(request, deps.projectId, deps.keys); // Checks who sends the request
      if (!login.emailVerified) throw new Refused(403, "email-not-verified"); // Refuses the request in this case: email not verified (HTTP 403)

      const listingId = readListingId(await request.json().catch(() => null)); // Reads the id of the listing
      const listing = await deps.loadListing(listingId, login.token); // Loads the listing
      if (!listing) throw new Refused(404, "listing-not-found"); // Refuses the request in this case: listing not found (HTTP 404)
      if (!isEligible(listing)) throw new Refused(409, "listing-not-active"); // Refuses the request in this case: listing not active (HTTP 409)
      return { listingId, ...await analyze(listing, login, deps) }; // Returns the observations
    });
}

async function analyze(listing: ListingData, { uid }: Login, deps: Deps) { // Makes the observations for a listing
  // Counted before the work, so that many requests at once cannot pass the limit.
  const use = await deps.takeUse(uid); // Counts the report first
  if (use === "total-limit") { // When everybody together reached the limit
    console.error("The daily limit for all users was reached"); // Writes it to the log
    throw new Refused(503, "ai-unavailable"); // Refuses the request: AI unavailable (HTTP 503)
  }
  if (use !== "ok") throw new Refused(429, "daily-limit"); // Refuses the request in this case: daily limit (HTTP 429)

  try { // Try this; errors are handled below
    const { photos, status } = await loadPhotos(listing.photoUrls, listing.sellerId, deps.download); // Loads the photos
    const findings = await askGemini( // Asks Gemini for observations
      buildGeminiInput(listing), // Only the fields that Gemini may see
      photos, // Passes on the photos
      deps.geminiKey(), // The secret Gemini key
      deps.fetch, // The web client
      deps.timeoutMs, // How long to wait
    );
    return { imageStatus: status, imagesAnalyzed: photos.length, ...findings }; // Returns the observations
  } catch (error) { // If anything goes wrong
    // Gemini did the work (or may have) after a timeout or a bad answer, and
    // that costs money, so those still count.
    const worked = error instanceof GeminiError && error.kind !== "provider"; // Whether Gemini may have done the work
    if (!worked) { // When it did not
      await deps.returnUse(uid).catch((e) => console.error("A use could not be returned", e)); // Gives the report back
    }
    if (error instanceof GeminiError) { // When Gemini had a problem
      console.error("Gemini call failed", error.kind, error.diagnostic); // Writes it to the log, without private data
      throw new Refused(...GEMINI_FAILURES[error.kind]); // Tells the app what went wrong
    }
    throw error; // Passes on other problems
  }
}

/** Accepts exactly { listingId }, so no listing fields or URLs get through. */
function readListingId(data: unknown): string { // Reads the id and allows nothing else
  if (typeof data === "object" && data !== null && Object.keys(data).length === 1) { // The data must have exactly one field
    const { listingId } = data as { listingId?: unknown }; // Takes the id
    if (isListingId(listingId)) return listingId; // Returns it when it looks right
  }
  throw new Refused(400, "invalid-listing-id"); // Refuses the request: invalid listing id (HTTP 400)
}
