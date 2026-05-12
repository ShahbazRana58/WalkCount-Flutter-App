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

  const fiveHoursAgo = new Date(Date.now() - 5 * 60 * 60 * 1000);
  const cutoffTimestamp = admin.firestore.Timestamp.fromDate(fiveHoursAgo);

  // 1. Array of varying messages to keep it fresh
  const messagesPool = [
    { title: "We miss you! 👋", body: "You haven't checked in for a while. Keep that streak alive!" },
    { title: "Time for a stroll? 👟", body: "A quick walk could help you hit your daily goal!" },
    { title: "Goal Update 📈", body: "Check your progress and see how close you are to finishing today's foundation." },
    { title: "Quick Break! 🧘", body: "Remember to take a 5-minute deep breathing break between tasks." }
  ];

  try {
    // 2. IMPORTANT: We only query users who:
    // - Were last active > 5 hours ago
    // - AND have NOT been notified since their last activity
    const usersSnapshot = await db.collection("users")
      .where("lastTokenUpdate", "<=", cutoffTimestamp)
      .where("lastInactivityNotify", "==", null) // Add this field to your user docs
      .get();

    if (usersSnapshot.empty) return;

    const messages = [];
    const batch = db.batch();

    usersSnapshot.forEach((doc) => {
      const userData = doc.data();
      const token = userData.fcmToken;

      if (token && typeof token === "string" && token.trim() !== "") {
        // Pick a random message
        const randomMsg = messagesPool[Math.floor(Math.random() * messagesPool.length)];

        messages.push({
          token: token,
          notification: randomMsg,
          data: { click_action: "FLUTTER_NOTIFICATION_CLICK", screen: "home" },
        });

        // 3. Mark user as "notified" so they aren't caught in the next hour's loop
        batch.update(doc.ref, { lastInactivityNotify: admin.firestore.FieldValue.serverTimestamp() });
      }
    });

    if (messages.length > 0) {
      await messaging.sendEach(messages);
      await batch.commit(); // Commit the "notified" status to Firestore
      console.log(`Sent ${messages.length} unique notifications.`);
    }

  } catch (error) {
    console.error("Error:", error);
  }
});

exports.hourlyActivityCheck = onSchedule("0 * * * *", async (event) => {
  const db = admin.firestore();

  // 1. Get Today's Date in YYYY-MM-DD format (Matching your Firestore IDs)
  // Note: Adjust timezone if your server and users are in different regions
  const todayDate = new Date().toISOString().split('T')[0];

  // Get current hour in UTC+5 (based on your screenshot's timestamp)
  const currentHour = new Date().getUTCHours() + 5;

  try {
    const usersSnapshot = await db.collection('users').get();

    const notificationPromises = usersSnapshot.docs.map(async (userDoc) => {
      const userData = userDoc.data();
      const userId = userDoc.id;
      const fcmToken = userData.fcmToken;

      if (!fcmToken) return;

      // 2. Access the specific date document in steps_history
      const stepDocRef = db.collection('users')
        .doc(userId)
        .collection('steps_history')
        .doc(todayDate);

      const stepDoc = await stepDocRef.get();

      // If document doesn't exist, we treat steps as 0
      const steps = stepDoc.exists ? (stepDoc.data().steps || 0) : 0;
      const notifiedCount = stepDoc.exists ? (stepDoc.data().notifiedCount || 0) : 0;
      const lastLevel = stepDoc.exists ? (stepDoc.data().lastLevel || "") : "";

      // 3. Notification Limit Guard (Max 4 per day)
      if (notifiedCount >= 4) return;

      // 4. Define Activity Level
      let currentLevel = "";
      if (steps < 500) {
        currentLevel = "low";
      } else if (steps >= 500 && steps < 1500) {
        currentLevel = "good";
      } else if (steps >= 1500) {
        currentLevel = "high";
      }

      // 5. Logic to trigger notification
      if (currentLevel !== "" && currentLevel !== lastLevel) {

        // Safety: Only send "Low/Zero Activity" nudges between 11:00 AM and 8:00 PM
        if (currentLevel === "low" && (currentHour < 10 || currentHour > 20)) {
          return;
        }

        let title = "";
        let body = "";

        if (currentLevel === "low") {
          title = "Let's get moving!";
          body = steps === 0
            ? "You haven't started yet today. How about a quick 5-minute walk?"
            : `You are at ${steps} steps. Keep pushing to hit your first 1,000!`;
        } else if (currentLevel === "good") {
          title = "Great Pace!";
          body = `5,000 steps reached! You are halfway to your goal. Keep it up!`;
        } else if (currentLevel === "high") {
          title = "Activity Goal Reached! 🔥";
          body = `Incredible! ${steps} steps. You have hit high activity status for today!`;
        }

        // Send the FCM message
        await admin.messaging().send({
          notification: { title, body },
          token: fcmToken,
        });

        // 6. Update the document to track levels and count
        const updateData = {
          notifiedCount: admin.firestore.FieldValue.increment(1),
          lastLevel: currentLevel
        };

        // If document didn't exist (0 steps case), we create it; otherwise, update it.
        if (!stepDoc.exists) {
          await stepDocRef.set({ ...updateData, steps: 0 });
        } else {
          await stepDocRef.update(updateData);
        }
      }
    });

    await Promise.all(notificationPromises);
    console.log("Hourly check completed successfully.");
  } catch (error) {
    console.error("Error in hourlyActivityCheck:", error);
  }
});