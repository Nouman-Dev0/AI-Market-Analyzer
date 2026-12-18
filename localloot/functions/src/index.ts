import { initializeApp } from "firebase-admin/app"; // Imports initializeApp from app
import { getFirestore } from "firebase-admin/firestore"; // Imports getFirestore from firestore
import { getStorage } from "firebase-admin/storage"; // Imports getStorage from storage
import { onCall } from "firebase-functions/https"; // Imports onCall from https
import { defineSecret } from "firebase-functions/params"; // Imports defineSecret from params

import { analyzeListing as analyze } from "./analyze.js"; // Imports analyzeListing as analyze from analyze.js
import { LISTING_FIELD_MASK } from "./listing.js"; // Imports LISTING_FIELD_MASK from listing.js
import { takeQuota } from "./quota.js"; // Imports takeQuota from quota.js

initializeApp(); // Connects to Firebase as the server

const geminiApiKey = defineSecret("GEMINI_API_KEY"); // The Gemini key, kept secret

/** Callable: { listingId } in, bounded observations out. See README.md. */
export const analyzeListing = onCall( // The function the app can call
  { // One message
    region: "us-central1", // keep in step with GeminiService in the app
    secrets: [geminiApiKey], // Gives the function its secret key
    timeoutSeconds: 90, // Stops after 90 seconds
    memory: "512MiB", // How much memory it may use
    // Photos are held in memory, and few instances keep the worst-case cost low.
    concurrency: 4, // Each copy handles 4 requests at a time
    maxInstances: 5, // At most 5 copies run at the same time
  },
  (request) => { // Runs for each request
    const db = getFirestore(); // Opens the database
    return analyze(request, { // Does the work with these tools
      loadListing: async (id) => { // How a listing is loaded
        const [document] = await db.getAll(db.collection("listings").doc(id), { // Gets the listing by its id
          fieldMask: LISTING_FIELD_MASK, // Reads only the fields that are needed
        });
        return document.data(); // Returns the fields
      },
      takeQuota: (uid) => takeQuota(db, uid), // Counts the request for the daily limit
      getBucket: () => { // How the photos are reached
        // Without the Storage emulator, waiting for the real one
        // would use up the time limit. The analysis is then text only.
        if (process.env.FUNCTIONS_EMULATOR === "true" && !process.env.FIREBASE_STORAGE_EMULATOR_HOST) { // Local test without local storage
          throw new Error("no Storage emulator"); // Never uses the real storage in a test
        }
        // The bucket the app uploads to (firebase_options.dart). Named here because
        // the local emulators default to the older appspot.com name.
        return getStorage().bucket(`${process.env.GCLOUD_PROJECT}.firebasestorage.app`); // The storage with the photos
      },
      getApiKey: () => geminiApiKey.value().trim(), // The key without extra spaces
    });
  },
);
