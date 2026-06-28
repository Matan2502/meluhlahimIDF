/**
 * Cloud Functions entry point for meluhlahimIDF.
 *
 * Initializes the Admin SDK exactly once, then re-exports every function so
 * the Firebase CLI can discover and deploy them.
 */
import * as admin from "firebase-admin";

// Guard against double initialization (e.g. when modules are hot-reloaded
// in the emulator). admin.apps holds all initialized apps.
if (admin.apps.length === 0) {
  admin.initializeApp();
}

export { onReportCreate } from "./onReportCreate";
export { onVoteCreate } from "./onVoteCreate";
export { expireReports } from "./expireReports";
export { aggregateHeatmap } from "./aggregateHeatmap";
export { onLocationApproved } from "./onLocationApproved";
export { computeVerified } from "./computeVerified";
