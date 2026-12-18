import { loadListing } from "../_shared/firestore.ts";
import { adminClient, FIREBASE_PROJECT, firebaseKeys, PHOTO_BUCKET } from "../_shared/project.ts";
import { createHandler } from "./handler.ts";
import { LISTING_FIELD_MASK } from "./listing.ts";

const supabase = adminClient();

Deno.serve(createHandler({
  projectId: FIREBASE_PROJECT,
  keys: firebaseKeys,
  loadListing: (id, token) => loadListing(FIREBASE_PROJECT, id, LISTING_FIELD_MASK, token),
  async takeUse(uid) {
    const { data, error } = await supabase.rpc("take_ai_use", { p_uid: uid });
    if (error) throw error;
    return data;
  },
  async returnUse(uid) {
    const { error } = await supabase.rpc("return_ai_use", { p_uid: uid });
    if (error) throw error;
  },
  async download(path) {
    const { data, error } = await supabase.storage.from(PHOTO_BUCKET).download(path);
    if (error) throw error;
    return new Uint8Array(await data.arrayBuffer());
  },
  geminiKey() {
    const key = Deno.env.get("GEMINI_API_KEY")?.trim();
    if (!key) throw new Error("The GEMINI_API_KEY secret is not set. See supabase/README.md");
    return key;
  },
}));
