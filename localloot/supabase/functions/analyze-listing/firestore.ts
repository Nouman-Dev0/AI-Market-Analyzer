/** Reads a listing as the person asking, so firestore.rules still apply. */
import { type ListingData, LISTING_FIELD_MASK } from "./listing.ts";

type Value = Record<string, unknown>;

export async function loadListing(
  projectId: string,
  listingId: string,
  token: string,
  fetchFn: typeof fetch = fetch,
): Promise<ListingData | undefined> {
  const mask = LISTING_FIELD_MASK.map((field) => `mask.fieldPaths=${field}`).join("&");
  const response = await fetchFn(
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/listings/${listingId}?${mask}`,
    { headers: { authorization: `Bearer ${token}` }, signal: AbortSignal.timeout(15_000) },
  );
  if (!response.ok) {
    await response.body?.cancel();
    if (response.status === 404) return undefined;
    throw new Error(`Firestore answered ${response.status}`);
  }
  const { fields = {} } = await response.json() as { fields?: Record<string, Value> };
  return Object.fromEntries(Object.entries(fields).map(([name, value]) => [name, decode(value)]));
}

/** Only the types a listing uses; anything else is ignored. */
function decode(value: Value): unknown {
  if ("stringValue" in value) return value.stringValue;
  if ("integerValue" in value) return Number(value.integerValue);
  if ("doubleValue" in value) return value.doubleValue;
  if ("arrayValue" in value) {
    return ((value.arrayValue as { values?: Value[] }).values ?? []).map(decode);
  }
  return null;
}
