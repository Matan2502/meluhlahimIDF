/**
 * statusAggregation
 *
 * Shared helpers that DERIVE zone and location status from their children,
 * so status is never a blind copy of a single report. Used by onReportCreate,
 * onVoteCreate (clean consensus) and expireReports.
 *
 * Rules:
 *  - zone.status     = active  if any ACTIVE mp/rsr report exists in the zone
 *                      clean   else if any ACTIVE clean report exists
 *                      unknown else
 *  - location.status = active  if any zone is active
 *                      clean   else if any zone is clean
 *                      unknown else
 */
import * as admin from "firebase-admin";

type Db = admin.firestore.Firestore;

/**
 * Recompute a single zone's status from its currently-active reports.
 * mp/rsr beat clean: a clean report can't whitewash a zone that still has an
 * active מ"צ/רס"ר report.
 */
export async function recomputeZoneStatus(
  db: Db,
  zoneId: string
): Promise<void> {
  const active = await db
    .collection("reports")
    .where("zoneId", "==", zoneId)
    .where("status", "==", "active")
    .get();

  let anyDirty = false;
  let anyClean = false;
  let dirtyReportId: string | null = null;

  for (const r of active.docs) {
    const type = r.get("type");
    if (type === "mp" || type === "rsr") {
      anyDirty = true;
      if (dirtyReportId === null) dirtyReportId = r.id;
    } else if (type === "clean") {
      anyClean = true;
    }
  }

  const status = anyDirty ? "active" : anyClean ? "clean" : "unknown";
  await db.collection("zones").doc(zoneId).set(
    {
      status,
      activeReportId: anyDirty ? dirtyReportId : null,
    },
    { merge: true }
  );
}

/**
 * Recompute a location's status by aggregating ALL of its zones.
 * active if any zone active, else clean if any zone clean, else unknown.
 */
export async function recomputeLocationStatus(
  db: Db,
  locationId: string
): Promise<void> {
  const zones = await db
    .collection("zones")
    .where("locationId", "==", locationId)
    .get();

  let anyActive = false;
  let anyClean = false;
  for (const z of zones.docs) {
    const s = z.get("status");
    if (s === "active") anyActive = true;
    else if (s === "clean") anyClean = true;
  }

  const status = anyActive ? "active" : anyClean ? "clean" : "unknown";
  await db
    .collection("locations")
    .doc(locationId)
    .set({ status }, { merge: true });
}
