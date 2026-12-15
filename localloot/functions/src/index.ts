import { initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";
import { getStorage } from "firebase-admin/storage";
import { onCall } from "firebase-functions/https";
import { defineSecret } from "firebase-functions/params";

import { analyzeListing as analyze } from "./analyze.js";
import { LISTING_FIELD_MASK } from "./listing.js";
import { takeQuota } from "./quota.js";

initializeApp();

const geminiApiKey = defineSecret("GEMINI_API_KEY");

/** Callable: { listingId } in, bounded observations out. See README.md. */
export const analyzeListing = onCall(
  {
    region: "us-central1", // keep in step with GeminiService in the app
    secrets: [geminiApiKey],
    timeoutSeconds: 90,
    memory: "512MiB",
    // Photos are held in memory, and few instances keep the worst-case cost low.
    concurrency: 4,
    maxInstances: 5,
  },
  (request) => {
    const db = getFirestore();
    return analyze(request, {
      loadListing: async (id) => {
        const [document] = await db.getAll(db.collection("listings").doc(id), {
          fieldMask: LISTING_FIELD_MASK,
        });
        return document.data();
      },
      takeQuota: (uid) => takeQuota(db, uid),
      getBucket: () => {
        // Without the Storage emulator, waiting for the real one
        // would use up the time limit. The analysis is then text only.
        if (process.env.FUNCTIONS_EMULATOR === "true" && !process.env.FIREBASE_STORAGE_EMULATOR_HOST) {
          throw new Error("no Storage emulator");
        }
        // The bucket the app uploads to (firebase_options.dart). Named here because
        // the local emulators default to the older appspot.com name.
        return getStorage().bucket(`${process.env.GCLOUD_PROJECT}.firebasestorage.app`);
      },
      getApiKey: () => geminiApiKey.value().trim(),
    });
  },
);
