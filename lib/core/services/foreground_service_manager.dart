import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import '../../main.dart'; // Import your main.dart to access startCallback

class ForegroundServiceManager {
  static Future<void> start() async {
    if (Platform.isAndroid) {
      // Only request if not already ignored
      bool isIgnored = await FlutterForegroundTask.isIgnoringBatteryOptimizations;
      if (!isIgnored) {
        await FlutterForegroundTask.requestIgnoreBatteryOptimization();
      }
    }
    // 1. Check/Request Notification Permission
    NotificationPermission notificationPermission =
    await FlutterForegroundTask.checkNotificationPermission();

    if (notificationPermission != NotificationPermission.granted) {
      notificationPermission = await FlutterForegroundTask.requestNotificationPermission();
    }

    if (notificationPermission != NotificationPermission.granted) {
      debugPrint("Notification permission denied.");
      return;
    }

    // 2. Start the service if not already running
    if (await FlutterForegroundTask.isRunningService) {
      // If running, send a data update to ensure the isolate refreshes its user context
      FlutterForegroundTask.sendDataToTask({'event': 'user_logged_in'});
      return;
    }

    await FlutterForegroundTask.startService(
      notificationTitle: 'WalkCount Active',
      notificationText: 'Counting your steps...',
      callback: startCallback, // This is your @pragma('vm:entry-point') function
    );
  }

  static Future<void> stop() async {
    await FlutterForegroundTask.stopService();
  }
}