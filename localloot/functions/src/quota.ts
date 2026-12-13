/** Per-user daily limit, because every Gemini call costs money. */
import type { Firestore } from "firebase-admin/firestore";

export const DAILY_LIMIT = 20;

export interface Usage {
  day: string;
  count: number;
}

/** The usage to store after one more call, or null when the limit is reached. */
export function nextUsage(previous: Partial<Usage> | undefined, day: string): Usage | null {
  const used = previous?.day === day ? Number(previous.count) || 0 : 0;
  return used >= DAILY_LIMIT ? null : { day, count: used + 1 };
}

/**
 * Counts the call before it is made, so failed and parallel calls count too.
 * One document per user, replaced each UTC day. Clients must not be able to
 * write aiUsage (see README).
 */
export function takeQuota(db: Firestore, uid: string): Promise<boolean> {
  const ref = db.collection("aiUsage").doc(uid);
  const day = new Date().toISOString().slice(0, 10);
  return db.runTransaction(async (transaction) => {
    const usage = nextUsage((await transaction.get(ref)).data(), day);
    if (!usage) return false;
    transaction.set(ref, usage);
    return true;
  });
}
