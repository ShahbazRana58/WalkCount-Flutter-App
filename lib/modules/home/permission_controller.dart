import 'package:permission_handler/permission_handler.dart';
import 'package:disable_battery_optimization/disable_battery_optimization.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkcount/modules/home/physical_activity_sheet.dart';
import 'package:walkcount/modules/home/system_settings_sheet.dart';

import '../../core/services/foreground_service_manager.dart';

class PermissionController extends GetxController {
  var isActivityGranted = false.obs;
  var isBatteryOptimized = false.obs; // true means restricted
  var isAutoStartEnabled = false.obs;
  var isNotificationGranted = false.obs;

  static const String _permsDoneKey = 'permissions_setup_complete';

  @override
  void onInit() {
    super.onInit();
    checkAllPermissions();
  }

  Future<void> checkAllPermissions() async {
    final prefs = await SharedPreferences.getInstance();
    final bool alreadyDone = prefs.getBool(_permsDoneKey) ?? false;
    // 1. Check Physical Activity
    isActivityGranted.value = await Permission.activityRecognition.isGranted;

    // 2. Check Battery Optimization (Protected Apps)
    bool? isOptimized = await DisableBatteryOptimization.isBatteryOptimizationDisabled;
    isBatteryOptimized.value = isOptimized ?? false;

    // 3. Check AutoStart (Manufacturer specific)
    bool? isAutoStart = await DisableBatteryOptimization.isAutoStartEnabled;
    isAutoStartEnabled.value = isAutoStart ?? false;

    // 4. Check Notification
    isNotificationGranted.value = await Permission.notification.isGranted;

    bool allGranted = isActivityGranted.value &&
        isBatteryOptimized.value &&
        isAutoStartEnabled.value &&
        isNotificationGranted.value;

    if (allGranted) {
      // Already set up — just make sure service is running
      await ForegroundServiceManager.start();
      if (!alreadyDone) {
        await prefs.setBool(_permsDoneKey, true);
      }
    } else if (!alreadyDone) {
      // First time or incomplete — show the flow
      showPermissionFlow();
    }
  }

  void showPermissionFlow() {
    if (!isActivityGranted.value) {
      Get.bottomSheet(PhysicalActivitySheet(), isDismissible: false);
    } else {
      Get.bottomSheet(SystemSettingsSheet(), isDismissible: false);
    }
  }

  Future<void> onAllPermissionsDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_permsDoneKey, true);
    await ForegroundServiceManager.start();
  }
}

