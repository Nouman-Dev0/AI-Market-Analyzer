/** Reads a listing as the person asking, so firestore.rules still apply. */
type Value = Record<string, unknown>; // Names the type "value"

export async function loadListing( // Loads a listing with the person's own login
  projectId: string, // The Firebase project
  listingId: string, // The id of the listing
  fieldsToRead: string[], // The fields that are needed
  token: string, // The login of the person
  fetchFn: typeof fetch = fetch, // The web client; a fake one in tests
): Promise<Record<string, unknown> | undefined> { // Returns the fields, or nothing
  const mask = fieldsToRead.map((field) => `mask.fieldPaths=${field}`).join("&"); // Asks only for these fields
  const response = await fetchFn( // Sends the request
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/listings/${listingId}?${mask}`, // The address of the listing in the database
    { headers: { authorization: `Bearer ${token}` }, signal: AbortSignal.timeout(15_000) }, // Adds the login; waits at most 15 seconds
  );
  if (!response.ok) { // When it did not work
    await response.body?.cancel(); // Throws the answer away
    if (response.status === 404) return undefined; // The listing does not exist
    throw new Error(`Firestore answered ${response.status}`); // Reports any other problem
  }
  const { fields = {} } = await response.json() as { fields?: Record<string, Value> }; // Reads the fields
  return Object.fromEntries(Object.entries(fields).map(([name, value]) => [name, decode(value)])); // Turns them into normal values
}

/** Only the types a listing uses; anything else is ignored. */
function decode(value: Value): unknown { // Turns one database value into a normal value
  if ("stringValue" in value) return value.stringValue; // A text
  if ("integerValue" in value) return Number(value.integerValue); // A whole number
  if ("doubleValue" in value) return value.doubleValue; // Another number
  if ("arrayValue" in value) { // A list
    return ((value.arrayValue as { values?: Value[] }).values ?? []).map(decode); // Turns each item into a normal value
  }
  return null; // Returns nothing
}
