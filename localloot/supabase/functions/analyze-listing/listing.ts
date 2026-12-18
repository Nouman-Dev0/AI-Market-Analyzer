/** Listing access rules, the Gemini input allowlist, and text redaction. */

export type ListingData = Record<string, unknown>;

/** Starts with a letter or digit, so "__reserved__" ids, ".", "/" never pass. */
const LISTING_ID = /^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$/;

export function isListingId(value: unknown): value is string {
  return typeof value === "string" && LISTING_ID.test(value);
}

/** Text fields Gemini may see, with the most characters we send of each. */
const TEXT_FIELDS = {
  brand: 60,
  model: 80,
  storage: 30,
  ram: 30,
  ptaStatus: 30,
  ageRange: 40,
  condition: 40,
  knownDefects: 1000,
  description: 3000,
  warranty: 300,
  repairHistory: 600,
} as const;

/**
 * The only fields read from Firestore. sellerId and photoUrls locate the photos
 * and sellerName is used to redact the name from free text; none is sent on.
 * sellerPhone, prices and city are never even loaded.
 */
export const LISTING_FIELD_MASK = [
  ...Object.keys(TEXT_FIELDS),
  "batteryHealth",
  "accessories",
  "status",
  "sellerId",
  "sellerName",
  "photoUrls",
];

/** Same rule as the app: only active listings are on the market. */
export function isEligible(listing: ListingData): boolean {
  return (listing.status ?? "active") === "active";
}

/** Money amounts, e.g. "Rs. 35,000", "PKR 40k", "1.2 lakh". */
export const MONEY =
  /(?:\b(?:rs|pkr|rupees)\b\.?|₨|\$)\s*\d[\d,.]*(?:\s*(?:k|lakh|lac|thousand)\b)?|\b\d[\d,.]*\s*(?:rs|pkr|rupees|lakh|lac)\b/i;

const PERSONAL = [
  /[^\s@]+@[^\s@]+\.[^\s@]+/g, // email
  /\b(?:https?:\/\/|www\.|wa\.me\/)\S+/gi, // links
  /\b\d{5}[- ]?\d{7}[- ]?\d\b/g, // CNIC
  /(?:\+|\b0|\b92)(?:[\s().-]{0,2}\d){8,}/g, // phone, any spacing
  /\b3\d{2}[\s.-]?\d{7}\b/g, // mobile without its leading 0
  /\d{9,}/g, // IMEI, account number
];

/** Removes contact details and identifiers people type into free text. */
export function redactPersonal(text: string): string {
  return PERSONAL.reduce((t, pattern) => t.replace(pattern, "[removed]"), text);
}

function cleanText(value: unknown, max: number, sellerName: string): string {
  if (typeof value !== "string") return "";
  let text = redactPersonal(value);
  if (sellerName.length >= 3) {
    const escaped = sellerName.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    text = text.replace(new RegExp(escaped, "gi"), "[removed]");
  }
  text = text.replace(new RegExp(MONEY.source, "gi"), "[price removed]");
  return text.trim().slice(0, max);
}

/** Builds what Gemini sees. Anything not named here is left out. */
export function buildGeminiInput(listing: ListingData): Record<string, unknown> {
  const sellerName = typeof listing.sellerName === "string" ? listing.sellerName.trim() : "";
  const input: Record<string, unknown> = {};
  for (const [field, max] of Object.entries(TEXT_FIELDS)) {
    const text = cleanText(listing[field], max, sellerName);
    if (text) input[field] = text;
  }
  const battery = listing.batteryHealth;
  if (typeof battery === "number" && battery >= 0 && battery <= 100) {
    input.batteryHealthPercentClaimed = battery;
  }
  if (Array.isArray(listing.accessories)) {
    const accessories = listing.accessories
      .slice(0, 10)
      .map((item) => cleanText(item, 40, sellerName))
      .filter(Boolean);
    if (accessories.length) input.accessories = accessories;
  }
  return input;
}
