/**
 * onLocationApproved
 *
 * Fires on updates to locationRequests/{requestId}. When the status transitions
 * to 'approved', notifies the requester (best-effort).
 */
import { onDocumentUpdated } from "firebase-functions/v2/firestore";
import { logger } from "firebase-functions/v2";

export const onLocationApproved = onDocumentUpdated(
  "locationRequests/{requestId}",
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after) return;

    // Only act on a real transition into 'approved'.
    if (before.status === "approved" || after.status !== "approved") {
      return;
    }

    const requesterId: string | undefined = after.requesterId;
    const name: string | undefined = after.name;

    // TODO: We do not currently persist FCM tokens per user, so we cannot send
    // a targeted push to the requester here. Options for later:
    //   - store users/{uid}.fcmTokens and use admin.messaging().sendEachForMulticast
    //   - subscribe the requester to a personal topic 'user_{uid}' on the client
    //     and admin.messaging().send({ topic: `user_${requesterId}`, ... }) here.
    // For now we just log so the function compiles and the event is observable.
    logger.info(
      `onLocationApproved: request ${event.params.requestId} approved ` +
        `(name="${name ?? "?"}", requester="${requesterId ?? "?"}"). ` +
        "Notification skipped — no FCM token store yet."
    );
  }
);
