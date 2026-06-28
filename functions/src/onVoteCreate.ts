/**
 * onVoteCreate
 *
 * Fires when a user casts a vote on a report (reports/{reportId}/userVotes/{voterUid}).
 * Updates the report's vote tallies, Laplace-smoothed confidence and expiry,
 * rewards the voter and (conditionally) the original reporter, updates the
 * reporter's accuracy, and applies "clean" consensus to the zone/location.
 */
import { onDocumentCreated } from "firebase-functions/v2/firestore";
import { logger } from "firebase-functions/v2";
import * as admin from "firebase-admin";
import { FieldValue, Timestamp } from "firebase-admin/firestore";
import { rankForPoints } from "./helpers";
import { recomputeLocationStatus } from "./statusAggregation";

// Expiry adjustments (in milliseconds).
const UPVOTE_EXTEND_MS = 15 * 60 * 1000; // +15 min
const DOWNVOTE_SHRINK_MS = 20 * 60 * 1000; // -20 min
const MIN_REMAINING_MS = 10 * 60 * 1000; // never below now + 10 min

// Thresholds.
const REPORTER_BONUS_UPVOTE_THRESHOLD = 3; // bonus when upvotes hits exactly 3
const REPORTER_BONUS_POINTS = 5;
const VOTER_POINTS = 2;
const CLEAN_CONSENSUS_UPVOTES = 5; // a clean report with >=5 upvotes wins

export const onVoteCreate = onDocumentCreated(
  "reports/{reportId}/userVotes/{voterUid}",
  async (event) => {
    const snap = event.data;
    if (!snap) {
      logger.warn("onVoteCreate: no snapshot data");
      return;
    }

    const { reportId, voterUid } = event.params;
    const voteData = snap.data();
    const vote: number = voteData.vote === -1 ? -1 : 1; // normalize to +1 / -1

    const db = admin.firestore();
    const reportRef = db.collection("reports").doc(reportId);

    // Values computed inside the transaction that we need afterwards.
    let reporterId: string | undefined;
    let reporterBonusEarned = false;
    let cleanConsensusReached = false;
    let locationId: string | undefined;
    let zoneId: string | undefined;

    // ---- Transactionally update the report -----------------------------
    try {
      await db.runTransaction(async (tx) => {
        const reportSnap = await tx.get(reportRef);
        if (!reportSnap.exists) {
          logger.warn(`onVoteCreate: report ${reportId} missing`);
          return;
        }
        const report = reportSnap.data() as FirebaseFirestore.DocumentData;

        reporterId = report.userId;
        locationId = report.locationId;
        zoneId = report.zoneId;
        const type: string = report.type ?? "mp";

        const prevUpvotes: number = report.upvotes ?? 0;
        const prevDownvotes: number = report.downvotes ?? 0;

        const upvotes = vote === 1 ? prevUpvotes + 1 : prevUpvotes;
        const downvotes = vote === -1 ? prevDownvotes + 1 : prevDownvotes;

        // Laplace-smoothed confidence in [0, 100].
        const confidence = Math.round(
          (100 * (upvotes + 1)) / (upvotes + downvotes + 2)
        );

        const updates: Record<string, unknown> = {
          upvotes: FieldValue.increment(vote === 1 ? 1 : 0),
          downvotes: FieldValue.increment(vote === -1 ? 1 : 0),
          confidence,
        };

        // Adjust expiry only for non-clean reports that have an expiry.
        if (type !== "clean" && report.expiresAt) {
          const currentExpiry: Timestamp = report.expiresAt;
          const nowMs = Date.now();
          let newExpiryMs = currentExpiry.toMillis();
          if (vote === 1) {
            newExpiryMs += UPVOTE_EXTEND_MS;
          } else {
            newExpiryMs -= DOWNVOTE_SHRINK_MS;
          }
          // Floor: never below now + 10 minutes.
          const floorMs = nowMs + MIN_REMAINING_MS;
          if (newExpiryMs < floorMs) {
            newExpiryMs = floorMs;
          }
          updates.expiresAt = Timestamp.fromMillis(newExpiryMs);
        }

        // Reporter bonus when upvotes crosses to exactly 3 on an upvote.
        if (vote === 1 && upvotes === REPORTER_BONUS_UPVOTE_THRESHOLD) {
          reporterBonusEarned = true;
        }

        // Clean consensus: a 'clean' report reaching >= 5 upvotes.
        if (type === "clean" && upvotes >= CLEAN_CONSENSUS_UPVOTES) {
          cleanConsensusReached = true;
          updates.status = "expired";
        }

        tx.update(reportRef, updates);
      });
    } catch (err) {
      logger.error("onVoteCreate: report transaction failed", err);
      return;
    }

    // ---- Reward the voter ----------------------------------------------
    try {
      const voterRef = db.collection("users").doc(voterUid);
      await db.runTransaction(async (tx) => {
        const voterSnap = await tx.get(voterRef);
        const currentPoints: number = voterSnap.exists
          ? (voterSnap.get("points") ?? 0)
          : 0;
        const newPoints = currentPoints + VOTER_POINTS;
        tx.set(
          voterRef,
          {
            points: FieldValue.increment(VOTER_POINTS),
            weeklyPoints: FieldValue.increment(VOTER_POINTS),
            displayRank: rankForPoints(newPoints),
          },
          { merge: true }
        );
      });
    } catch (err) {
      logger.error("onVoteCreate: failed to reward voter", err);
    }

    // ---- Update the reporter's stats / accuracy ------------------------
    // Skip self-votes affecting accuracy edge cases? We still credit the
    // reporter; a voter rarely votes on their own report in practice.
    if (reporterId) {
      try {
        const reporterRef = db.collection("users").doc(reporterId);
        await db.runTransaction(async (tx) => {
          const repSnap = await tx.get(reporterRef);
          const upRecv: number = repSnap.exists
            ? (repSnap.get("upvotesReceived") ?? 0)
            : 0;
          const downRecv: number = repSnap.exists
            ? (repSnap.get("downvotesReceived") ?? 0)
            : 0;

          const newUp = vote === 1 ? upRecv + 1 : upRecv;
          const newDown = vote === -1 ? downRecv + 1 : downRecv;
          const denom = newUp + newDown;
          const accuracy = denom > 0 ? newUp / denom : 0;

          const currentPoints: number = repSnap.exists
            ? (repSnap.get("points") ?? 0)
            : 0;
          const bonus = reporterBonusEarned ? REPORTER_BONUS_POINTS : 0;
          const newPoints = currentPoints + bonus;

          const updates: Record<string, unknown> = {
            upvotesReceived: FieldValue.increment(vote === 1 ? 1 : 0),
            downvotesReceived: FieldValue.increment(vote === -1 ? 1 : 0),
            accuracy,
          };
          if (bonus > 0) {
            updates.points = FieldValue.increment(bonus);
            updates.weeklyPoints = FieldValue.increment(bonus);
            updates.displayRank = rankForPoints(newPoints);
          }
          tx.set(reporterRef, updates, { merge: true });
        });
      } catch (err) {
        logger.error("onVoteCreate: failed to update reporter stats", err);
      }
    }

    // ---- Apply clean consensus to zone, then re-aggregate location -----
    // The zone is confirmed clean, but the location must be RE-DERIVED from
    // all its zones (not blindly set clean) so a sibling zone with an active
    // מ"צ keeps the whole base dirty.
    if (cleanConsensusReached && zoneId) {
      try {
        await db
          .collection("zones")
          .doc(zoneId)
          .set({ status: "clean", activeReportId: null }, { merge: true });
        if (locationId) {
          await recomputeLocationStatus(db, locationId);
        }
      } catch (err) {
        logger.error("onVoteCreate: failed to apply clean consensus", err);
      }
    }
  }
);
