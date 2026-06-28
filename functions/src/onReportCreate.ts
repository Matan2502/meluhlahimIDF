/**
 * onReportCreate
 *
 * Fires when a new report document is created. Awards points to the reporter,
 * updates their stats / display rank, and sends an FCM push to subscribers of
 * the location's topic.
 */
import { onDocumentCreated } from "firebase-functions/v2/firestore";
import { logger } from "firebase-functions/v2";
import * as admin from "firebase-admin";
import { FieldValue } from "firebase-admin/firestore";
import { rankForPoints, reportTypeLabel } from "./helpers";
import {
  recomputeZoneStatus,
  recomputeLocationStatus,
} from "./statusAggregation";

// Base point award per report type.
const POINTS_BY_TYPE: Record<string, number> = {
  mp: 10,
  rsr: 10,
  clean: 8,
};

export const onReportCreate = onDocumentCreated(
  "reports/{reportId}",
  async (event) => {
    const snap = event.data;
    if (!snap) {
      logger.warn("onReportCreate: no snapshot data");
      return;
    }

    const report = snap.data();
    const userId: string | undefined = report.userId;
    const type: string = report.type ?? "mp";
    const isAnonymous: boolean = report.isAnonymous === true;
    const locationId: string | undefined = report.locationId;
    const zoneId: string | undefined = report.zoneId;

    const db = admin.firestore();

    // ---- Derive zone + location status from all reports (server-owned) ---
    // The client optimistically sets the zone status for instant UI, but the
    // authoritative aggregation lives here: a zone is dirty if ANY active
    // mp/rsr report exists in it, and a base is dirty if ANY zone is dirty.
    // This prevents a single "clean" report from whitewashing a whole base.
    if (zoneId) {
      try {
        await recomputeZoneStatus(db, zoneId);
      } catch (err) {
        logger.error("onReportCreate: failed to recompute zone status", err);
      }
    }
    if (locationId) {
      try {
        await recomputeLocationStatus(db, locationId);
      } catch (err) {
        logger.error(
          "onReportCreate: failed to recompute location status",
          err
        );
      }
    }

    // ---- Award points to the reporter ----------------------------------
    // Skip entirely if there is no associated user (defensive).
    if (userId) {
      const base = POINTS_BY_TYPE[type] ?? 10;
      // Anonymous reports earn half the points (rounded).
      const awarded = isAnonymous ? Math.round(base * 0.5) : base;

      const userRef = db.collection("users").doc(userId);

      try {
        await db.runTransaction(async (tx) => {
          const userSnap = await tx.get(userRef);
          const currentPoints: number = userSnap.exists
            ? (userSnap.get("points") ?? 0)
            : 0;
          const newPoints = currentPoints + awarded;

          const updates: Record<string, unknown> = {
            points: FieldValue.increment(awarded),
            weeklyPoints: FieldValue.increment(awarded),
            totalReports: FieldValue.increment(1),
            displayRank: rankForPoints(newPoints),
          };
          if (isAnonymous) {
            updates.anonymousReports = FieldValue.increment(1);
          }

          // Use set+merge so a brand-new user document is created cleanly.
          tx.set(userRef, updates, { merge: true });
        });
      } catch (err) {
        logger.error("onReportCreate: failed to award points", err);
      }
    } else {
      logger.info("onReportCreate: report has no userId, skipping point award");
    }

    // ---- Notify subscribers via FCM topic ------------------------------
    if (locationId) {
      try {
        // Look up the location name for a friendlier notification body.
        let locationName = "מיקום";
        const locSnap = await db.collection("locations").doc(locationId).get();
        if (locSnap.exists) {
          locationName = locSnap.get("name") ?? locationName;
        }

        const typeLabel = reportTypeLabel(type);
        await admin.messaging().send({
          topic: `loc_${locationId}`,
          notification: {
            title: "דיווח חדש",
            body: `דיווח ${typeLabel} ב${locationName}`,
          },
        });
      } catch (err) {
        // FCM is best-effort; never fail the function over a push error.
        logger.warn("onReportCreate: FCM send failed", err);
      }
    }
  }
);
