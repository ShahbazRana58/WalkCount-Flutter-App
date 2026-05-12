import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:pedometer/pedometer.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notification_service.dart';

class StepTrackerProvider {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  String get currentUserId => _auth.currentUser?.uid ?? "";
  int get todaySteps => _todaySteps;

  int _todaySteps = 0;
  int _lastSyncedSteps = 0;
  bool _isOnline = true;
  int _pendingSteps = 0;
  String _pendingDate = '';
  bool _isPaused = false;

  late FlutterLocalNotificationsPlugin _localNotifications;

  // Call this once in startTracking()
  Future<void> _initLocalNotifications() async {
    _localNotifications = FlutterLocalNotificationsPlugin();
    const AndroidInitializationSettings initializationSettingsAndroid =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await _localNotifications.initialize(initializationSettings);
  }

  Future<void> _restorePauseState(SharedPreferences prefs) async {
    _isPaused = prefs.getBool('is_tracking_paused') ?? false;
  }

  Future<void> pauseTracking() async {
    _isPaused = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_tracking_paused', true);
  }

  Future<void> resumeTracking() async {
    _isPaused = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_tracking_paused', false);
  }

  bool get isPaused => _isPaused;

  void _setupConnectivityListener() {
    Connectivity().onConnectivityChanged.listen((List<ConnectivityResult> results) {
      bool wasOffline = !_isOnline;
      _isOnline = results.isNotEmpty &&
          results.any((r) => r != ConnectivityResult.none);

      if (wasOffline && _isOnline && _pendingSteps > 0) {
        debugPrint("Back online. Syncing pending steps: $_pendingSteps");
        _syncToFirebase(_pendingDate, _pendingSteps, force: true);
        _pendingSteps = 0;
      }
    });
  }

  Future<void> startTracking() async {
    await Future.delayed(const Duration(seconds: 2));
    if (_auth.currentUser == null) {
      print("No user found in background isolate yet.");
      return;
    }

    await _initLocalNotifications();
    _setupConnectivityListener();

    final prefs = await SharedPreferences.getInstance();
    String today = DateTime.now().toIso8601String().split('T')[0];

    _todaySteps = prefs.getInt('last_calc_steps_$today') ?? 0;
    _lastSyncedSteps = _todaySteps;

    await _restorePauseState(prefs);

    // Fetch and cache the newest daily goal from Firestore if online
    await _updateCachedGoal(prefs);

    try {
      Pedometer.stepCountStream.listen((StepCount event) {
        _processSensorData(event.steps, today, prefs);
      }, onError: (error) {
        debugPrint("Pedometer not available on this device: $error");
      });
    } catch (e) {
      debugPrint("Could not initialize Pedometer: $e");
    }
  }

  /// Restores/caches the daily goal from the cloud or sets a default.
  Future<void> _updateCachedGoal(SharedPreferences prefs) async {
    try {
      final results = await Connectivity().checkConnectivity();
      bool isOffline = results.isEmpty || results.first == ConnectivityResult.none;

      if (!isOffline && currentUserId.isNotEmpty) {
        final doc = await _firestore.collection('users').doc(currentUserId).get();
        if (doc.exists && doc.data()!.containsKey('daily_goal')) {
          int goal = doc.data()!['daily_goal'] ?? 6000;
          await prefs.setInt('cached_daily_goal', goal);
          return;
        }
      }
    } catch (e) {
      debugPrint("Could not fetch daily goal from cloud: $e");
    }

    // Set default if never cached before
    if (prefs.getInt('cached_daily_goal') == null) {
      await prefs.setInt('cached_daily_goal', 6000);
    }
  }

  void _processSensorData(int totalSensorSteps, String date, SharedPreferences prefs) async {
    if (_isPaused) return;
    int? savedBaseline = prefs.getInt('baseline_$date');
    int? lastSensorValue = prefs.getInt('last_sensor_val');

    if (lastSensorValue != null && totalSensorSteps < lastSensorValue && totalSensorSteps < 100) {
      savedBaseline = totalSensorSteps - _todaySteps;
      if (savedBaseline < 0) savedBaseline = 0;
      await prefs.setInt('baseline_$date', savedBaseline);
      debugPrint("Reboot detected. New baseline: $savedBaseline");
    }

    if (savedBaseline == null) {
      savedBaseline = totalSensorSteps;
      await prefs.setInt('baseline_$date', savedBaseline);
      _lastSyncedSteps = 0;
      debugPrint("Baseline set: $savedBaseline");
    }

    int newSteps = totalSensorSteps - savedBaseline;
    if (newSteps < 0) newSteps = 0;

    _todaySteps = newSteps;

    await prefs.setInt('last_sensor_val', totalSensorSteps);
    await prefs.setInt('last_calc_steps_$date', _todaySteps);

    // 1. Check if the goal has been reached
    _checkGoalAchievement(date, _todaySteps, prefs);

    // Sync every 10 steps
    if ((_todaySteps - _lastSyncedSteps).abs() >= 10) {
      _syncToFirebase(date, _todaySteps);
      // _lastSyncedSteps = _todaySteps;
    }
  }

  void _checkGoalAchievement(String date, int currentSteps, SharedPreferences prefs) async {
    int dailyGoal = prefs.getInt('cached_daily_goal') ?? 6000;
    bool hasNotifiedToday = prefs.getBool('goal_notified_$date') ?? false;

    int weightedSteps = (currentSteps / 1.5).round();
    if (weightedSteps >= dailyGoal && !hasNotifiedToday) {
      final String title = 'Goal Reached! 🎉';
      final String body = 'Congratulations! You have completed your daily goal of $dailyGoal steps.';

      // 1. Save the notification to Firestore first
      await _saveNotificationToFirestore(
        title: title,
        body: body,
        type: 'goal_reached',
      );

      // 2. Trigger the local notification for that instant feedback
      await NotificationService().showNotification(
        title: title,
        body: body,
      );

      // 3. Mark as notified locally in SharedPreferences to prevent duplicate alerts
      await prefs.setBool('goal_notified_$date', true);
    }
  }

  Future<void> _saveNotificationToFirestore({
    required String title,
    required String body,
    required String type,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('notifications')
          .add({
        'title': title,
        'body': body,
        'type': type,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false, // Useful for unread indicators on your notifications page
      });

      debugPrint("Notification successfully saved to database.");
    } catch (e) {
      debugPrint("Failed to save notification to database: $e");
    }
  }

  void _syncToFirebase(String date, int steps, {bool force = false}) async {
    List<ConnectivityResult> results = await Connectivity().checkConnectivity();
    bool offline = results.isEmpty ||
        (results.length == 1 && results.first == ConnectivityResult.none);

    if (offline) {
      _pendingSteps = steps;
      _pendingDate = date;
      return;
    }

    final user = _auth.currentUser;
    if (user == null || currentUserId.isEmpty) return;

    // 1. Calculate the 'Weighted' version of current total steps
    int currentWeightedTotal = (steps / 1.5).round();

    // 2. Calculate the 'Weighted' version of where we were at the last sync
    int lastWeightedTotal = (_lastSyncedSteps / 1.5).round();

    // 3. The increment is the difference between these two rounded totals
    int weightedIncrement = currentWeightedTotal - lastWeightedTotal;

    try {
      WriteBatch batch = _firestore.batch();
      DocumentReference historyRef = _firestore
          .collection('users')
          .doc(currentUserId)
          .collection('steps_history')
          .doc(date);

      DocumentReference userRef = _firestore.collection('users').doc(
          currentUserId);

      // Update the daily document with the current rounded total
      batch.set(historyRef, {
        'steps': currentWeightedTotal,
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Only increment lifetime if the rounded difference is > 0
      if (weightedIncrement > 0) {
        batch.set(userRef, {
          'total_lifetime_steps': FieldValue.increment(weightedIncrement),
          'last_active': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      await batch.commit();

      // IMPORTANT: Update _lastSyncedSteps with the RAW value
      // to keep the comparison consistent next time.
      _lastSyncedSteps = steps;

      debugPrint(
          "Synced: $currentWeightedTotal (Weighted), Increment: $weightedIncrement");
    } catch (e) {
      _pendingSteps = steps;
      _pendingDate = date;
    }
  }
}