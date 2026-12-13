/** The analyzeListing request, from sign-in check to validated answer. */
import { logger } from "firebase-functions";
import { HttpsError, type FunctionsErrorCode } from "firebase-functions/https";

import { askGemini, GeminiError, type GeminiFailure, type Observations } from "./gemini.js";
import { buildGeminiInput, isEligible, isListingId, type ListingData } from "./listing.js";
import { errorCode, loadPhotos, type ImageStatus, type PhotoBucket } from "./photos.js";

export interface AnalyzeRequest {
  auth?: { uid: string; token: { email_verified?: boolean } };
  data: unknown;
}

export interface AnalyzeDeps {
  loadListing(id: string): Promise<ListingData | undefined>;
  takeQuota(uid: string): Promise<boolean>;
  getBucket(): PhotoBucket;
  getApiKey(): string;
  fetch?: typeof fetch;
  timeoutMs?: number;
}

export interface AnalyzeResponse extends Observations {
  listingId: string;
  imageStatus: ImageStatus;
  imagesAnalyzed: number;
}

/** Every error carries a reason, so the app can tell them apart. */
function fail(code: FunctionsErrorCode, reason: string, message: string): HttpsError {
  return new HttpsError(code, message, { reason });
}

const GEMINI_FAILURES: Record<GeminiFailure, [FunctionsErrorCode, string, string]> = {
  timeout: ["deadline-exceeded", "ai-timeout", "The analysis took too long. Please try again."],
  provider: ["unavailable", "ai-unavailable", "The analysis service is unavailable. Please try again later."],
  "invalid-response": ["internal", "ai-invalid-response", "The analysis could not be completed. Please try again."],
};

export async function analyzeListing(request: AnalyzeRequest, deps: AnalyzeDeps): Promise<AnalyzeResponse> {
  try {
    return await run(request, deps);
  } catch (error) {
    if (error instanceof HttpsError) throw error;
    if (error instanceof GeminiError) {
      logger.error("Gemini call failed", { kind: error.kind, diagnostic: error.diagnostic });
      throw fail(...GEMINI_FAILURES[error.kind]);
    }
    // The message may quote listing content, so it is not logged.
    logger.error("analyzeListing failed", {
      name: error instanceof Error ? error.name : "unknown",
      code: errorCode(error),
    });
    throw fail("internal", "server-error", "Something went wrong on the server. Please try again.");
  }
}

async function run({ auth, data }: AnalyzeRequest, deps: AnalyzeDeps): Promise<AnalyzeResponse> {
  if (!auth) throw fail("unauthenticated", "signed-out", "Please log in to continue.");
  if (auth.token.email_verified !== true) {
    throw fail("permission-denied", "email-not-verified", "Please verify your email first.");
  }

  const listingId = readListingId(data);
  const listing = await deps.loadListing(listingId);
  if (!listing) throw fail("not-found", "listing-not-found", "This listing no longer exists.");
  if (!isEligible(listing)) {
    throw fail("failed-precondition", "listing-not-active", "This phone is no longer for sale.");
  }
  if (!(await deps.takeQuota(auth.uid))) {
    throw fail("resource-exhausted", "daily-limit", "You have reached today's analysis limit. Try again tomorrow.");
  }

  const { photos, status } = await loadPhotos(deps.getBucket, listing.sellerId, listingId);
  const observations = await askGemini(
    buildGeminiInput(listing),
    photos,
    deps.getApiKey(),
    deps.fetch,
    deps.timeoutMs,
  );
  return { listingId, imageStatus: status, imagesAnalyzed: photos.length, ...observations };
}

/** Accepts exactly { listingId }, so no listing fields or URLs get through. */
function readListingId(data: unknown): string {
  if (typeof data === "object" && data !== null && Object.keys(data).length === 1) {
    const { listingId } = data as { listingId?: unknown };
    if (isListingId(listingId)) return listingId;
  }
  throw fail("invalid-argument", "invalid-listing-id", "This listing could not be identified.");
}
