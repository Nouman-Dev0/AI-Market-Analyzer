/**
 * Sellers' phone numbers, for people logged in with Firebase.
 *
 *   PUT  { "phone": "03001234567" }  saves your own number
 *   POST { "listingId": "..." }      -> { "phone": "..." } of the seller
 *
 * A number is only given for a phone that is for sale, to people with a
 * verified email, and for a limited number of sellers a day.
 */
import type { JWTVerifyGetKey } from "jose"; // Imports JWTVerifyGetKey from jose
import { answer, isId, type Login, readLogin, Refused } from "../_shared/login.ts"; // Imports answer, isId, Login, readLogin, Refused from login.ts

export interface Deps { // The shape of deps
  projectId: string; // The project id
  keys: JWTVerifyGetKey; // Google's public keys
  loadListing(id: string, token: string): Promise<Record<string, unknown> | undefined>; // Must provide: load listing
  save(uid: string, phone: string): Promise<void>; // Must provide: save
  /** See migrations/ for the limit. */
  view(buyer: string, seller: string): Promise<{ result: "ok" | "no-contact" | "limit"; phone?: string }>; // Must provide: view
}

export function createHandler(deps: Deps) { // Builds the function from its parts
  return (request: Request): Promise<Response> => // Runs for each request
    answer(async () => { // Always gives an answer
      if (request.method !== "PUT" && request.method !== "POST") throw new Refused(405, "bad-request"); // Refuses the request in this case: bad request (HTTP 405)
      const login = await readLogin(request, deps.projectId, deps.keys); // Checks who sends the request
      const body = await request.json().catch(() => null); // Reads the data that was sent
      return request.method === "PUT" // Decides what to do
        ? await save(body?.phone, login, deps) // Saves the user's own number
        : await view(body?.listingId, login, deps); // or shows the number of a seller
    });
}

async function save(phone: unknown, { uid }: Login, deps: Deps) { // Saves a phone number
  if (typeof phone !== "string" || !/^\+?\d{7,15}$/.test(phone)) throw new Refused(400, "bad-phone"); // Refuses the request in this case: bad phone (HTTP 400)
  await deps.save(uid, phone); // Saves it for the signed-in person only
  return { saved: true }; // Says that it worked
}

async function view(listingId: unknown, login: Login, deps: Deps) { // Shows the number of a seller
  if (!login.emailVerified) throw new Refused(403, "email-not-verified"); // Refuses the request in this case: email not verified (HTTP 403)
  if (!isId(listingId)) throw new Refused(400, "bad-request"); // Refuses the request in this case: bad request (HTTP 400)

  // The seller comes from the listing, so nobody can ask for just anyone's number.
  const listing = await deps.loadListing(listingId, login.token); // Loads the listing
  if (!listing || !isId(listing.sellerId)) throw new Refused(404, "listing-not-found"); // Refuses the request in this case: listing not found (HTTP 404)
  if ((listing.status ?? "active") !== "active") throw new Refused(409, "listing-not-active"); // Refuses the request in this case: listing not active (HTTP 409)

  const { result, phone } = await deps.view(login.uid, listing.sellerId); // Asks the database, which also counts it
  if (result === "limit") throw new Refused(429, "daily-limit"); // Refuses the request in this case: daily limit (HTTP 429)
  if (result !== "ok" || !phone) throw new Refused(404, "no-contact"); // Refuses the request in this case: no contact (HTTP 404)
  return { phone }; // Returns the number
}
