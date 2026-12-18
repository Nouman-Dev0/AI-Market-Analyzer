/** The analyzeListing request, from sign-in check to validated answer. */
import { logger } from "firebase-functions"; // Imports logger from firebase-functions
import { HttpsError, type FunctionsErrorCode } from "firebase-functions/https"; // Imports HttpsError, FunctionsErrorCode from https

import { askGemini, GeminiError, type Findings, type GeminiFailure } from "./gemini.js"; // Imports askGemini, GeminiError, Findings, GeminiFailure from gemini.js
import { buildGeminiInput, isEligible, isListingId, type ListingData } from "./listing.js"; // Imports buildGeminiInput, isEligible, isListingId, ListingData from listing.js
import { errorCode, loadPhotos, type ImageStatus, type PhotoBucket } from "./photos.js"; // Imports errorCode, loadPhotos, ImageStatus, PhotoBucket from photos.js

export interface AnalyzeRequest { // The shape of analyze request
  auth?: { uid: string; token: { email_verified?: boolean } }; // Who sends the request, if signed in
  data: unknown; // The data that was sent
}

export interface AnalyzeDeps { // The shape of analyze deps
  loadListing(id: string): Promise<ListingData | undefined>; // Must provide: load listing
  takeQuota(uid: string): Promise<boolean>; // Must provide: take quota
  getBucket(): PhotoBucket; // Must provide: get bucket
  getApiKey(): string; // Must provide: get api key
  fetch?: typeof fetch; // The web client (optional)
  timeoutMs?: number; // How long to wait (optional)
}

export interface AnalyzeResponse extends Findings { // The shape of analyze response
  listingId: string; // The id of the listing
  imageStatus: ImageStatus; // Whether the photos could be checked
  imagesAnalyzed: number; // The number of photos checked
}

/** Every error carries a reason, so the app can tell them apart. */
function fail(code: FunctionsErrorCode, reason: string, message: string): HttpsError { // Builds an error for the app
  return new HttpsError(code, message, { reason }); // The code, the message and a short reason
}

const GEMINI_FAILURES: Record<GeminiFailure, [FunctionsErrorCode, string, string]> = { // What to tell the app for each Gemini problem
  timeout: ["deadline-exceeded", "ai-timeout", "The analysis took too long. Please try again."], // Gemini was too slow
  provider: ["unavailable", "ai-unavailable", "The analysis service is unavailable. Please try again later."], // Gemini could not be reached
  "invalid-response": ["internal", "ai-invalid-response", "The analysis could not be completed. Please try again."], // Gemini gave an answer that cannot be used
};

export async function analyzeListing(request: AnalyzeRequest, deps: AnalyzeDeps): Promise<AnalyzeResponse> { // Makes the AI observations and handles errors
  try { // Try this; errors are handled below
    return await run(request, deps); // Does the work
  } catch (error) { // If anything goes wrong
    if (error instanceof HttpsError) throw error; // Passes on errors that are already clear
    if (error instanceof GeminiError) { // When Gemini had a problem
      logger.error("Gemini call failed", { kind: error.kind, diagnostic: error.diagnostic }); // Writes it to the log, without private data
      throw fail(...GEMINI_FAILURES[error.kind]); // Tells the app what went wrong
    }
    // The message may quote listing content, so it is not logged.
    logger.error("analyzeListing failed", { // Writes unknown problems to the log
      name: error instanceof Error ? error.name : "unknown", // The kind of error
      code: errorCode(error), // The code of the error
    });
    throw fail("internal", "server-error", "Something went wrong on the server. Please try again."); // Tells the app about a server problem
  }
}

async function run({ auth, data }: AnalyzeRequest, deps: AnalyzeDeps): Promise<AnalyzeResponse> { // The steps of one request
  if (!auth) throw fail("unauthenticated", "signed-out", "Please log in to continue."); // Stops when nobody is signed in
  if (auth.token.email_verified !== true) { // When the email is not verified
    throw fail("permission-denied", "email-not-verified", "Please verify your email first."); // Stops and says so
  }

  const listingId = readListingId(data); // Reads the id of the listing
  const listing = await deps.loadListing(listingId); // Loads the listing
  if (!listing) throw fail("not-found", "listing-not-found", "This listing no longer exists."); // Stops when it does not exist
  if (!isEligible(listing)) { // When the phone is not for sale
    throw fail("failed-precondition", "listing-not-active", "This phone is no longer for sale."); // Stops and says so
  }
  if (!(await deps.takeQuota(auth.uid))) { // When the daily limit is reached
    throw fail("resource-exhausted", "daily-limit", "You have reached today's analysis limit. Try again tomorrow."); // Stops and says so
  }

  const { photos, status } = await loadPhotos(deps.getBucket, listing.sellerId, listingId); // Loads the photos
  const findings = await askGemini( // Asks Gemini for observations
    buildGeminiInput(listing), // Only the fields that Gemini may see
    photos, // Passes on the photos
    deps.getApiKey(), // The secret Gemini key
    deps.fetch, // The web client
    deps.timeoutMs, // How long to wait
  );
  return { listingId, imageStatus: status, imagesAnalyzed: photos.length, ...findings }; // Returns the observations to the app
}

/** Accepts exactly { listingId }, so no listing fields or URLs get through. */
function readListingId(data: unknown): string { // Reads the id and allows nothing else
  if (typeof data === "object" && data !== null && Object.keys(data).length === 1) { // The data must have exactly one field
    const { listingId } = data as { listingId?: unknown }; // Takes the id
    if (isListingId(listingId)) return listingId; // Returns it when it looks right
  }
  throw fail("invalid-argument", "invalid-listing-id", "This listing could not be identified."); // Stops when it is not a valid id
}
