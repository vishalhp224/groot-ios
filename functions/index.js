const {setGlobalOptions} = require("firebase-functions");
const {onDocumentCreated} = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");

setGlobalOptions({maxInstances: 10});
admin.initializeApp();

exports.sendNotificationOnUserAction = onDocumentCreated(
    "user_actions/{actionId}",
    async (event) => {
      const actionData = event.data.data();
      if (!actionData) return;

      const userDoc = await admin
          .firestore()
          .collection("users")
          .doc(actionData.userId)
          .get();

      const fcmToken = userDoc.exists ? userDoc.data().fcmToken : null;
      if (!fcmToken) return;

      await admin.messaging().send({
        token: fcmToken,
        notification: {
          title: actionData.title || "Action Completed",
          body: actionData.body || "Your request was processed.",
        },
        android: {
          notification: {
            channelId: "high_importance_channel",
          },
        },
      });
    },
);
