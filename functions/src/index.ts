import { initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";
import { getMessaging } from "firebase-admin/messaging";
import { onDocumentUpdated } from "firebase-functions/v2/firestore";

initializeApp();

/**
 * Sends a push when an order becomes ready.
 * The app also shows an in-app banner from the order stream, so CafeQ
 * still works if this function is not deployed.
 */
export const notifyOrderReady = onDocumentUpdated(
  "orders/{orderId}",
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after) return;
    if (before.status === "ready" || after.status !== "ready") return;

    const userId = after.userId;
    if (typeof userId !== "string" || userId.length === 0) return;

    const user = await getFirestore().collection("users").doc(userId).get();
    const token = user.data()?.fcmToken;
    if (typeof token !== "string" || token.length === 0) return;

    const tokenNo = after.tokenNo ?? "";
    const cafeteriaName =
      typeof after.cafeteriaName === "string" ? after.cafeteriaName : "the cafeteria";

    await getMessaging().send({
      token,
      notification: {
        title: "Your order is ready",
        body: `Token ${tokenNo} at ${cafeteriaName} is ready for pickup.`,
      },
      data: {
        orderId: event.params.orderId,
        status: "ready",
      },
    });
  },
);
