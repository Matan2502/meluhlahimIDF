/**
 * expireReports
 *
 * Scheduled every 5 minutes. Marks active reports whose expiresAt has passed
 * as 'expired', then recomputes the affected zones and their parent locations.
 *
 * Writes are batched (<= 500 operations per batch) for safety.
 */
import { onSchedule } from "firebase-functions/v2/scheduler";
import { logger } from "firebase-functions/v2";
import * as admin from "firebase-admin";
import { Timestamp } from "firebase-admin/firestore";
import {
  recomputeZoneStatus,
  recomputeLocationStatus,
} from "./statusAggregation";

const BATCH_LIMIT = 500;

export const expireReports = onSchedule("every 5 minutes", async () => {
  const db = admin.firestore();
  const now = Timestamp.now();

  // ---- Find expired-but-still-active reports ---------------------------
  const expiredSnap = await db
    .collection("reports")
    .where("status", "==", "active")
    .where("expiresAt", "<=", now)
    .get();

  if (expiredSnap.empty) {
    logger.info("expireReports: nothing to expire");
    return;
  }

  // Collect affected zones so we can recompute them afterwards.
  const affectedZoneIds = new Set<string>();

  // Mark reports expired in batches of <= 500.
  let batch = db.batch();
  let ops = 0;
  for (const doc of expiredSnap.docs) {
    batch.update(doc.ref, { status: "expired" });
    ops++;
    const zoneId = doc.get("zoneId");
    if (zoneId) affectedZoneIds.add(zoneId);

    if (ops >= BATCH_LIMIT) {
      await batch.commit();
      batch = db.batch();
      ops = 0;
    }
  }
  if (ops > 0) {
    await batch.commit();
  }
  logger.info(
    `expireReports: expired ${expiredSnap.size} report(s) across ` +
      `${affectedZoneIds.size} zone(s)`
  );

  // ---- Recompute each affected zone ------------------------------------
  // Track parent locations so we can recompute their status once.
  const affectedLocationIds = new Set<string>();

  for (const zoneId of affectedZoneIds) {
    try {
      const zoneSnap = await db.collection("zones").doc(zoneId).get();
      if (!zoneSnap.exists) continue;

      const locationId: string | undefined = zoneSnap.get("locationId");
      if (locationId) affectedLocationIds.add(locationId);

      // Re-derive the zone status from its remaining active reports
      // (mp/rsr beat clean; no active report -> unknown).
      await recomputeZoneStatus(db, zoneId);
    } catch (err) {
      logger.error(`expireReports: failed to recompute zone ${zoneId}`, err);
    }
  }

  // ---- Recompute each affected location from its zones -----------------
  for (const locationId of affectedLocationIds) {
    try {
      await recomputeLocationStatus(db, locationId);
    } catch (err) {
      logger.error(
        `expireReports: failed to recompute location ${locationId}`,
        err
      );
    }
  }
});
