import { loadListing } from "../_shared/firestore.ts"; // Imports loadListing from firestore.ts
import { adminClient, FIREBASE_PROJECT, firebaseKeys } from "../_shared/project.ts"; // Imports adminClient, FIREBASE_PROJECT, firebaseKeys from project.ts
import { createHandler } from "./handler.ts"; // Imports createHandler from handler.ts

const supabase = adminClient(); // Connects to Supabase as the server

Deno.serve(createHandler({ // Starts the function
  projectId: FIREBASE_PROJECT, // The project id
  keys: firebaseKeys, // Google's public keys
  loadListing: (id, token) => loadListing(FIREBASE_PROJECT, id, ["sellerId", "status"], token), // How a listing is loaded
  async save(uid, phone) { // Saves a phone number
    const { error } = await supabase.from("seller_contacts") // Opens the table with the numbers
      .upsert({ uid, phone, updated_at: new Date().toISOString() }); // Adds it, or replaces the old one
    if (error) throw error; // Stops if the database reported an error
  },
  async view(buyer, seller) { // Gets the number of a seller
    const { data, error } = await supabase.rpc("view_seller_contact", { p_buyer: buyer, p_seller: seller }); // Asks the database, which also checks the limit
    if (error) throw error; // Stops if the database reported an error
    return data; // Returns whether it was allowed
  },
}));
