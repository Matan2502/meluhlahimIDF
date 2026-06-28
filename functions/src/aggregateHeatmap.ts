/**
 * aggregateHeatmap
 *
 * Scheduled every 24 hours. For each location, scans mp/rsr reports from the
 * last 8 weeks, buckets them by (weekday, hour) of createdAt, and writes the
 * average count per bucket (across the weeks observed) plus the sample size to
 * heatmapData/{locationId}/hourly/{weekday}_{hour padded to 2 digits}.
 *
 * NOTE: For the MVP we treat createdAt as UTC when deriving weekday/hour.
 * Israel is UTC+2/+3, so buckets may be shifted vs. local time. Acceptable for
 * now; revisit with a proper tz library if local-hour accuracy is needed.
 */
import { onSchedule } from "firebase-functions/v2/scheduler";
import { logger } from "firebase-functions/v2";
import * as admin from "firebase-admin";
import { Timestamp } from "firebase-admin/firestore";

const WEEKS_LOOKBACK = 8;
const MS_PER_WEEK = 7 * 24 * 60 * 60 * 1000;
const BATCH_LIMIT = 500;

export const aggregateHeatmap = onSchedule("every 24 hours", async () => {
  const db = admin.firestore();
  const cutoff = Timestamp.fromMillis(Date.now() - WEEKS_LOOKBACK * MS_PER_WEEK);

  const locationsSnap = await db.collection("locations").get();
  if (locationsSnap.empty) {
    logger.info("aggregateHeatmap: no locations");
    return;
  }

  for (const locDoc of locationsSnap.docs) {
    const locationId = locDoc.id;
    try {
      // Pull recent mp/rsr reports for this location.
      // 'in' supports up to 10 values; ['mp','rsr'] is well within that.
      const reportsSnap = await db
        .collection("reports")
        .where("locationId", "==", locationId)
        .where("type", "in", ["mp", "rsr"])
        .where("createdAt", ">=", cutoff)
        .get();

      if (reportsSnap.empty) continue;

      // bucketKey "weekday_hour" -> total report count in that bucket.
      const bucketCounts = new Map<string, number>();
      // bucketKey -> set of distinct "week indices" (to know how many weeks
      // contributed, so the average is over weeks observed, not over 8).
      const bucketWeeks = new Map<string, Set<number>>();

      for (const r of reportsSnap.docs) {
        const createdAt: Timestamp | undefined = r.get("createdAt");
        if (!createdAt) continue;
        const date = createdAt.toDate();

        // UTC weekday (0=Sun..6=Sat) and hour (0..23). See header note re: tz.
        const weekday = date.getUTCDay();
        const hour = date.getUTCHours();
        const key = `${weekday}_${String(hour).padStart(2, "0")}`;

        bucketCounts.set(key, (bucketCounts.get(key) ?? 0) + 1);

        // Week index relative to the cutoff, so repeated weekday/hour slots
        // across different calendar weeks are counted separately.
        const weekIndex = Math.floor(
          (createdAt.toMillis() - cutoff.toMillis()) / MS_PER_WEEK
        );
        if (!bucketWeeks.has(key)) bucketWeeks.set(key, new Set<number>());
        bucketWeeks.get(key)!.add(weekIndex);
      }

      // Write buckets to the location's hourly subcollection in batches.
      const hourlyCol = db
        .collection("heatmapData")
        .doc(locationId)
        .collection("hourly");

      let batch = db.batch();
      let ops = 0;
      for (const [key, total] of bucketCounts) {
        const weeksObserved = bucketWeeks.get(key)?.size ?? 1;
        const avgReportsCount = total / weeksObserved;

        batch.set(
          hourlyCol.doc(key),
          {
            avgReportsCount,
            sampleSize: total,
            lastUpdated: Timestamp.now(),
          },
          { merge: true }
        );
        ops++;
        if (ops >= BATCH_LIMIT) {
          await batch.commit();
          batch = db.batch();
          ops = 0;
        }
      }
      if (ops > 0) {
        await batch.commit();
      }
    } catch (err) {
      logger.error(
        `aggregateHeatmap: failed for location ${locationId}`,
        err
      );
    }
  }

  logger.info("aggregateHeatmap: completed");
});
