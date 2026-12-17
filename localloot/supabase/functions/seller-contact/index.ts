import { loadListing } from "../_shared/firestore.ts";
import { adminClient, FIREBASE_PROJECT, firebaseKeys } from "../_shared/project.ts";
import { createHandler } from "./handler.ts";

const supabase = adminClient();

Deno.serve(createHandler({
  projectId: FIREBASE_PROJECT,
  keys: firebaseKeys,
  loadListing: (id, token) => loadListing(FIREBASE_PROJECT, id, ["sellerId", "status"], token),
  async save(uid, phone) {
    const { error } = await supabase.from("seller_contacts")
      .upsert({ uid, phone, updated_at: new Date().toISOString() });
    if (error) throw error;
  },
  async view(buyer, seller) {
    const { data, error } = await supabase.rpc("view_seller_contact", { p_buyer: buyer, p_seller: seller });
    if (error) throw error;
    return data;
  },
}));
