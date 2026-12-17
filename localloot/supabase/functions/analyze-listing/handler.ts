/**
 * AI observations about one listing, for people logged in with Firebase.
 *
 *   POST { "listingId": "..." }
 *
 * It never returns a price or verdict: the app decides those with fixed rules.
 */
import type { JWTVerifyGetKey } from "jose";
import { answer, type Login, readLogin, Refused } from "../_shared/login.ts";
import { askGemini, GeminiError, type GeminiFailure } from "./gemini.ts";
import { buildGeminiInput, isEligible, isListingId, type ListingData } from "./listing.ts";
import { type Download, loadPhotos } from "./photos.ts";

export interface Deps {
  projectId: string;
  keys: JWTVerifyGetKey;
  loadListing(id: string, token: string): Promise<ListingData | undefined>;
  /** Counts one use. See migrations/ for the limits. */
  takeUse(uid: string): Promise<"ok" | "user-limit" | "total-limit">;
  /** Gives the use back when the person got nothing for it. */
  returnUse(uid: string): Promise<void>;
  download: Download;
  geminiKey(): string;
  fetch?: typeof fetch;
  timeoutMs?: number;
}

const GEMINI_FAILURES: Record<GeminiFailure, [number, string]> = {
  timeout: [504, "ai-timeout"],
  provider: [503, "ai-unavailable"],
  "invalid-response": [502, "ai-invalid-response"],
};

export function createHandler(deps: Deps) {
  return (request: Request): Promise<Response> =>
    answer(async () => {
      if (request.method !== "POST") throw new Refused(405, "bad-request");
      const login = await readLogin(request, deps.projectId, deps.keys);
      if (!login.emailVerified) throw new Refused(403, "email-not-verified");

      const listingId = readListingId(await request.json().catch(() => null));
      const listing = await deps.loadListing(listingId, login.token);
      if (!listing) throw new Refused(404, "listing-not-found");
      if (!isEligible(listing)) throw new Refused(409, "listing-not-active");
      return { listingId, ...await analyze(listing, login, deps) };
    });
}

async function analyze(listing: ListingData, { uid }: Login, deps: Deps) {
  // Counted before the work, so that many requests at once cannot pass the limit.
  const use = await deps.takeUse(uid);
  if (use === "total-limit") {
    console.error("The daily limit for all users was reached");
    throw new Refused(503, "ai-unavailable");
  }
  if (use !== "ok") throw new Refused(429, "daily-limit");

  try {
    const { photos, status } = await loadPhotos(listing.photoUrls, listing.sellerId, deps.download);
    const findings = await askGemini(
      buildGeminiInput(listing),
      photos,
      deps.geminiKey(),
      deps.fetch,
      deps.timeoutMs,
    );
    return { imageStatus: status, imagesAnalyzed: photos.length, ...findings };
  } catch (error) {
    // Gemini did the work (or may have) after a timeout or a bad answer, and
    // that costs money, so those still count.
    const worked = error instanceof GeminiError && error.kind !== "provider";
    if (!worked) {
      await deps.returnUse(uid).catch((e) => console.error("A use could not be returned", e));
    }
    if (error instanceof GeminiError) {
      console.error("Gemini call failed", error.kind, error.diagnostic);
      throw new Refused(...GEMINI_FAILURES[error.kind]);
    }
    throw error;
  }
}

/** Accepts exactly { listingId }, so no listing fields or URLs get through. */
function readListingId(data: unknown): string {
  if (typeof data === "object" && data !== null && Object.keys(data).length === 1) {
    const { listingId } = data as { listingId?: unknown };
    if (isListingId(listingId)) return listingId;
  }
  throw new Refused(400, "invalid-listing-id");
}
