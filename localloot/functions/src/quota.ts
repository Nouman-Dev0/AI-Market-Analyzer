/** Per-user daily limit, because every Gemini call costs money. */
import type { Firestore } from "firebase-admin/firestore"; // Imports Firestore from firestore

export const DAILY_LIMIT = 20; // Reports a person can get each day

export interface Usage { // The shape of usage
  day: string; // The day
  count: number; // How many reports
}

/** The usage to store after one more call, or null when the limit is reached. */
export function nextUsage(previous: Partial<Usage> | undefined, day: string): Usage | null { // Counts one more, if the limit allows it
  const used = previous?.day === day ? Number(previous.count) || 0 : 0; // Starts at zero on a new day
  return used >= DAILY_LIMIT ? null : { day, count: used + 1 }; // Nothing at the limit, otherwise one more
}

/**
 * Counts the call before it is made, so failed and parallel calls count too.
 * One document per user, replaced each UTC day. Clients must not be able to
 * write aiUsage (see README).
 */
export function takeQuota(db: Firestore, uid: string): Promise<boolean> { // Counts a report for a person
  const ref = db.collection("aiUsage").doc(uid); // The place where the count is stored
  const day = new Date().toISOString().slice(0, 10); // Today's date
  return db.runTransaction(async (transaction) => { // Reads and writes in one step
    const usage = nextUsage((await transaction.get(ref)).data(), day); // Adds one to the stored count
    if (!usage) return false; // The limit is reached
    transaction.set(ref, usage); // Stores the new count
    return true; // Returns yes
  });
}
