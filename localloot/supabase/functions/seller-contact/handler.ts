/**
 * Sellers' phone numbers, for people logged in with Firebase.
 *
 *   PUT  { "phone": "03001234567" }  saves your own number
 *   POST { "listingId": "..." }      -> { "phone": "..." } of the seller
 *
 * A number is only given for a phone that is for sale, to people with a
 * verified email, and for a limited number of sellers a day.
 */
import type { JWTVerifyGetKey } from "jose";
import { answer, isId, type Login, readLogin, Refused } from "../_shared/login.ts";

export interface Deps {
  projectId: string;
  keys: JWTVerifyGetKey;
  loadListing(id: string, token: string): Promise<Record<string, unknown> | undefined>;
  save(uid: string, phone: string): Promise<void>;
  /** See migrations/ for the limit. */
  view(buyer: string, seller: string): Promise<{ result: "ok" | "no-contact" | "limit"; phone?: string }>;
}

export function createHandler(deps: Deps) {
  return (request: Request): Promise<Response> =>
    answer(async () => {
      if (request.method !== "PUT" && request.method !== "POST") throw new Refused(405, "bad-request");
      const login = await readLogin(request, deps.projectId, deps.keys);
      const body = await request.json().catch(() => null);
      return request.method === "PUT"
        ? await save(body?.phone, login, deps)
        : await view(body?.listingId, login, deps);
    });
}

async function save(phone: unknown, { uid }: Login, deps: Deps) {
  if (typeof phone !== "string" || !/^\+?\d{7,15}$/.test(phone)) throw new Refused(400, "bad-phone");
  await deps.save(uid, phone);
  return { saved: true };
}

async function view(listingId: unknown, login: Login, deps: Deps) {
  if (!login.emailVerified) throw new Refused(403, "email-not-verified");
  if (!isId(listingId)) throw new Refused(400, "bad-request");

  // The seller comes from the listing, so nobody can ask for just anyone's number.
  const listing = await deps.loadListing(listingId, login.token);
  if (!listing || !isId(listing.sellerId)) throw new Refused(404, "listing-not-found");
  if ((listing.status ?? "active") !== "active") throw new Refused(409, "listing-not-active");

  const { result, phone } = await deps.view(login.uid, listing.sellerId);
  if (result === "limit") throw new Refused(429, "daily-limit");
  if (result !== "ok" || !phone) throw new Refused(404, "no-contact");
  return { phone };
}
