/**
 * computeVerified
 *
 * Scheduled every 24 hours. Grants "verified reporter" status to users with
 * >= 50 total reports and >= 0.8 accuracy, and revokes it from previously
 * verified users who no longer qualify. Writes are batched (<= 500 ops).
 */
import { onSchedule } from "firebase-functions/v2/scheduler";
import { logger } from "firebase-functions/v2";
import * as admin from "firebase-admin";
import { FieldValue } from "firebase-admin/firestore";

const MIN_REPORTS = 50;
const MIN_ACCURACY = 0.8;
const BATCH_LIMIT = 500;

export const computeVerified = onSchedule("every 24 hours", async () => {
  const db = admin.firestore();

  const usersSnap = await db.collection("users").get();
  if (usersSnap.empty) {
    logger.info("computeVerified: no users");
    return;
  }

  let batch = db.batch();
  let ops = 0;
  let granted = 0;
  let revoked = 0;

  const flush = async () => {
    if (ops > 0) {
      await batch.commit();
      batch = db.batch();
      ops = 0;
    }
  };

  for (const doc of usersSnap.docs) {
    const totalReports: number = doc.get("totalReports") ?? 0;
    const accuracy: number = doc.get("accuracy") ?? 0;
    const isVerified: boolean = doc.get("isVerifiedReporter") === true;

    const qualifies =
      totalReports >= MIN_REPORTS && accuracy >= MIN_ACCURACY;

    if (qualifies && !isVerified) {
      // Newly qualifies -> grant.
      batch.set(
        doc.ref,
        {
          isVerifiedReporter: true,
          verifiedAt: FieldValue.serverTimestamp(),
        },
        { merge: true }
      );
      ops++;
      granted++;
    } else if (!qualifies && isVerified) {
      // No longer qualifies -> revoke (clear verifiedAt as well).
      batch.set(
        doc.ref,
        {
          isVerifiedReporter: false,
          verifiedAt: null,
        },
        { merge: true }
      );
      ops++;
      revoked++;
    }

    if (ops >= BATCH_LIMIT) {
      await flush();
    }
  }

  await flush();
  logger.info(
    `computeVerified: granted ${granted}, revoked ${revoked}`
  );
});
