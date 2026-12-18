/** Listing access rules, the Gemini input allowlist, and text redaction. */

export type ListingData = Record<string, unknown>; // Names the type "listing data"

/** Starts with a letter or digit, so "__reserved__" ids, ".", "/" never pass. */
const LISTING_ID = /^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$/; // The pattern of a valid listing id

export function isListingId(value: unknown): value is string { // Checks whether a value is a valid id
  return typeof value === "string" && LISTING_ID.test(value); // It must be text and fit the pattern
}

/** Text fields Gemini may see, with the most characters we send of each. */
const TEXT_FIELDS = { // The texts Gemini may see, with their longest length
  brand: 60, // The brand: at most 60 letters
  model: 80, // The model: at most 80 letters
  storage: 30, // The storage: at most 30 letters
  ram: 30, // The RAM: at most 30 letters
  ptaStatus: 30, // The PTA status: at most 30 letters
  ageRange: 40, // The age range: at most 40 letters
  condition: 40, // The condition: at most 40 letters
  knownDefects: 1000, // The known defects: at most 1000 letters
  description: 3000, // The description: at most 3000 letters
  warranty: 300, // The warranty: at most 300 letters
  repairHistory: 600, // The repair history: at most 600 letters
} as const; // These values never change

/**
 * The only fields read from Firestore. sellerId and photoUrls locate the photos
 * and sellerName is used to redact the name from free text; none is sent on.
 * sellerPhone, prices and city are never even loaded.
 */
export const LISTING_FIELD_MASK = [ // The only fields read from the database
  ...Object.keys(TEXT_FIELDS), // All texts from above
  "batteryHealth", // Field: the battery health in percent
  "accessories", // Field: the included accessories
  "status", // Field: the current status
  "sellerId", // Field: the seller's user id
  "sellerName", // Field: the seller's name
  "photoUrls", // Field: the photo links
];

/** Same rule as the app: only active listings are on the market. */
export function isEligible(listing: ListingData): boolean { // Whether the phone is for sale
  return (listing.status ?? "active") === "active"; // Old listings without a status count as active
}

/** Money amounts, e.g. "Rs. 35,000", "PKR 40k", "1.2 lakh". */
export const MONEY = // Finds amounts of money
  /(?:\b(?:rs|pkr|rupees)\b\.?|₨|\$)\s*\d[\d,.]*(?:\s*(?:k|lakh|lac|thousand)\b)?|\b\d[\d,.]*\s*(?:rs|pkr|rupees|lakh|lac)\b/i; // For example "Rs. 35,000" or "40 lakh"

const PERSONAL = [ // Finds personal details
  /[^\s@]+@[^\s@]+\.[^\s@]+/g, // email
  /\b(?:https?:\/\/|www\.|wa\.me\/)\S+/gi, // links
  /\b\d{5}[- ]?\d{7}[- ]?\d\b/g, // CNIC
  /(?:\+|\b0|\b92)(?:[\s().-]{0,2}\d){8,}/g, // phone, any spacing
  /\b3\d{2}[\s.-]?\d{7}\b/g, // mobile without its leading 0
  /\d{9,}/g, // IMEI, account number
];

/** Removes contact details and identifiers people type into free text. */
export function redactPersonal(text: string): string { // Removes personal details from a text
  return PERSONAL.reduce((t, pattern) => t.replace(pattern, "[removed]"), text); // Replaces each one with "[removed]"
}

function cleanText(value: unknown, max: number, sellerName: string): string { // Prepares one text for Gemini
  if (typeof value !== "string") return ""; // Anything that is not text becomes empty
  let text = redactPersonal(value); // Removes contact details
  if (sellerName.length >= 3) { // When the seller's name is long enough
    const escaped = sellerName.replace(/[.*+?^${}()|[\]\\]/g, "\\$&"); // Makes the name safe for searching
    text = text.replace(new RegExp(escaped, "gi"), "[removed]"); // Removes the name too
  }
  text = text.replace(new RegExp(MONEY.source, "gi"), "[price removed]"); // Removes prices
  return text.trim().slice(0, max); // Cuts the text to its longest length
}

/** Builds what Gemini sees. Anything not named here is left out. */
export function buildGeminiInput(listing: ListingData): Record<string, unknown> { // Builds what Gemini may see
  const sellerName = typeof listing.sellerName === "string" ? listing.sellerName.trim() : ""; // The seller's name, only to remove it
  const input: Record<string, unknown> = {}; // Starts with nothing
  for (const [field, max] of Object.entries(TEXT_FIELDS)) { // Goes through the allowed texts
    const text = cleanText(listing[field], max, sellerName); // Cleans this text
    if (text) input[field] = text; // Adds it when something is left
  }
  const battery = listing.batteryHealth; // The battery health
  if (typeof battery === "number" && battery >= 0 && battery <= 100) { // When it is a sensible number
    input.batteryHealthPercentClaimed = battery; // Adds it as a claim of the seller
  }
  if (Array.isArray(listing.accessories)) { // When there is a list of accessories
    const accessories = listing.accessories // Takes the accessories
      .slice(0, 10) // At most ten
      .map((item) => cleanText(item, 40, sellerName)) // Cleans each one
      .filter(Boolean); // Leaves out empty ones
    if (accessories.length) input.accessories = accessories; // Adds them when some are left
  }
  return input; // Returns what Gemini may see
}
