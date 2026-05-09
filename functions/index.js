const { onSchedule } = require("firebase-functions/v2/scheduler");
const admin = require("firebase-admin");

// Initialize the Admin SDK if it hasn't been initialized already
if (admin.apps.length === 0) {
  admin.initializeApp();
}

/**
 * Scheduled function to check for inactive users every hour.
 * Sends a push notification to those who haven't opened the app in 5+ hours.
 */
exports.sendInactivityNotification = onSchedule("every 1 hours", async (event) => {
  const db = admin.firestore();
  const messaging = admin.messaging();

  // 1. Calculate the cutoff timestamp (Current Time - 5 Hours)
  const fiveHoursAgo = new Date(Date.now() - 5 * 60 * 60 * 1000);
  const cutoffTimestamp = admin.firestore.Timestamp.fromDate(fiveHoursAgo);

  console.log(`Checking for users inactive since: ${fiveHoursAgo.toISOString()}`);

  try {
    // 2. Query Firestore for users who opened the app more than 5 hours ago
    // We filter by 'lastTokenUpdate' <= cutoffTimestamp
    const usersSnapshot = await db.collection("users")
      .where("lastTokenUpdate", "<=", cutoffTimestamp)
      .get();

    if (usersSnapshot.empty) {
      console.log("No inactive users found.");
      return;
    }

    const messages = [];

    // 3. Iterate through matching users and extract valid FCM tokens
    usersSnapshot.forEach((doc) => {
      const userData = doc.data();
      const token = userData.fcmToken;

      // Ensure the user has a valid FCM token saved
      if (token && typeof token === "string" && token.trim() !== "") {
        messages.push({
          token: token,
          notification: {
            title: "We miss you! 👋",
            body: "You haven't checked in for a while. Open the app to keep your streak going!",
          },
          // Optional: Add custom data payload for deep-linking/analytics
          data: {
            click_action: "FLUTTER_NOTIFICATION_CLICK",
            screen: "home",
          },
        });
      }
    });

    if (messages.length === 0) {
      console.log("No valid FCM tokens found among inactive users.");
      return;
    }

    console.log(`Sending notifications to ${messages.length} users...`);

    // 4. Send notifications in batches of up to 500 (FCM limit for sendEach)
    // For smaller user bases, sending directly is fine. For larger, chunk the array.
    const response = await messaging.sendEach(messages);

    console.log(`Successfully sent ${response.successCount} messages.`);
    if (response.failureCount > 0) {
      console.error(`Failed to send ${response.failureCount} messages.`);
      response.responses.forEach((resp, idx) => {
        if (!resp.success) {
          console.error(`Error sending to token ${messages[idx].token}:`, resp.error);
        }
      });
    }

  } catch (error) {
    console.error("Error executing inactivity notification job:", error);
  }
});