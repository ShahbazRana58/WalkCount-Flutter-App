import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:walkcount/core/translations/app_languages.dart';
import 'package:walkcount/modules/auth/splash.dart';
import 'package:workmanager/workmanager.dart';
import 'core/services/step_tracker_provider.dart';
import 'notification_handler.dart';

// 1. Requirement for Foreground Task: The entry point for the background isolate
@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(MyTaskHandler());
}
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    try {
      // 1. Check if the foreground service is already running
      bool isRunning = await FlutterForegroundTask.isRunningService;

      if (!isRunning) {
        print("WorkManager: Foreground service is dead. Restarting...");

        // 2. Restart the foreground service just like your manager does
        await FlutterForegroundTask.startService(
          notificationTitle: 'WalkCount Active',
          notificationText: 'Resuming step counting...',
          callback: startCallback,
        );
      } else {
        print("WorkManager: Foreground service is running fine.");
      }
    } catch (e) {
      print("WorkManager error: $e");
    }
    return Future.value(true);
  });
}

class MyTaskHandler extends TaskHandler {
  late StepTrackerProvider _provider;

  // Updated to return Future<void> as per new version requirements
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          name: 'background_instance', // Giving it a unique name helps avoid conflicts
          options: const FirebaseOptions(
            apiKey: 'AIzaSyCJ3vMr5aC7IKhx_xRWVzX8-c_ViQOzuv8',
            appId: '1:402681754403:android:62ffe377210dac944dd296',
            messagingSenderId: '402681754403',
            projectId: 'walkcount-30f32',
            storageBucket: 'walkcount-30f32.firebasestorage.app',
          ),
        );
      } else {
        bool exists = Firebase.apps.any((app) => app.name == 'background_instance');
        if (!exists) {
          await Firebase.initializeApp(
            name: 'background_instance', // Giving it a unique name helps avoid conflicts
            options: const FirebaseOptions(
              apiKey: 'AIzaSyCJ3vMr5aC7IKhx_xRWVzX8-c_ViQOzuv8',
              appId: '1:402681754403:android:62ffe377210dac944dd296',
              messagingSenderId: '402681754403',
              projectId: 'walkcount-30f32',
              storageBucket: 'walkcount-30f32.firebasestorage.app',
            ),
          );
        }
      }
      _provider = StepTrackerProvider();
      await _provider.startTracking();
    } catch (e) {
      print("Background Firebase Error: $e");
    }
  }

  // Updated syntax for onRepeatEvent
  @override
  void onRepeatEvent(DateTime timestamp) {
    FlutterForegroundTask.updateService(
      notificationTitle: 'WalkCount Active',
      notificationText: _provider.isPaused
          ? 'Tracking paused — tap to resume'
          : 'Steps today: ${_provider.todaySteps}',
    );
  }

  // Updated to return Future<void>
  @override
  Future<void> onDestroy(DateTime timestamp, bool isAppKilled) async {
    // Cleanup logic
  }

  @override
  void onReceiveData(Object data) {
    if (data is Map) {
      if (data['event'] == 'user_logged_in') {
        _provider.startTracking();
      } else if (data['event'] == 'pause_tracking') {
        _provider.pauseTracking();
      } else if (data['event'] == 'resume_tracking') {
        _provider.resumeTracking();
      }
    }
  }

}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Check if Firebase is already initialized to avoid "Duplicate App" errors
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (e) {
    debugPrint("Firebase init failed: $e");
  }

  // Initialize WorkManager with the callback dispatcher
  await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: false // Set to true only for local debugging/logs
  );

  // Register the periodic task
  await Workmanager().registerPeriodicTask(
    "restart_foreground_service_task", // Unique ID
    "restartForegroundService",       // Task Name
    frequency: const Duration(minutes: 15), // Android executes this every 15 mins
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    constraints: Constraints(
      networkType: NetworkType.notRequired,
      requiresBatteryNotLow: false,
      requiresCharging: false,
      requiresDeviceIdle: false,
      requiresStorageNotLow: false,
    ),
  );

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // Initialize Foreground Task Settings
  _initForegroundTask();

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  ));

  runApp(const MyApp());
}

void _initForegroundTask() {
  FlutterForegroundTask.init(
    androidNotificationOptions: AndroidNotificationOptions(
      channelId: 'step_tracker_channel',
      channelName: 'Step Tracking Notification',
      channelDescription: 'Maintains step counting in the background',
      channelImportance: NotificationChannelImportance.LOW, // Increase importance
      priority: NotificationPriority.LOW,
    ),
    iosNotificationOptions: const IOSNotificationOptions(
      showNotification: true,
      playSound: false,
    ),
    foregroundTaskOptions: ForegroundTaskOptions(
      eventAction: ForegroundTaskEventAction.repeat(10000),
      autoRunOnBoot: true,
      allowWakeLock: true,
      allowWifiLock: true,
      stopWithTask: false,
      allowAutoRestart: true,
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'WALK COUNT',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      translations: AppTranslations(),
      locale: Locale('en', 'US'),
      fallbackLocale: Locale('en', 'US'),
      home: const SplashScreen(),
      // home: const Welcome(),
    );
  }
}