import 'dart:ui';
import 'package:disable_battery_optimization/disable_battery_optimization.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:walkcount/modules/home/permission_controller.dart';

class SystemSettingsSheet extends StatelessWidget {
  final controller = Get.find<PermissionController>();

  SystemSettingsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.01),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(
              color: Colors.white.withOpacity(0.1),
              width: 1.5,
            ),
          ),
          child: Obx(() => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),
                  const Text(
                    "Permission required",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Get.back(),
                    icon: Icon(Icons.close, color: Colors.white.withOpacity(0.5)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                "Required for reliable step counting",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 32),
              _settingTile("Protected apps", controller.isBatteryOptimized.value, () async {
                await DisableBatteryOptimization.showDisableBatteryOptimizationSettings();
                controller.isBatteryOptimized.value = true;
              }),
              const SizedBox(height: 12),
              _settingTile("Auto start", controller.isAutoStartEnabled.value, () async {
                await DisableBatteryOptimization.showEnableAutoStartSettings(
                    "Enable Auto-start",
                    "Please enable auto-start for WalkCount to always count your steps.");
                controller.isAutoStartEnabled.value = true;
              }),
              const SizedBox(height: 12),
              _settingTile("Notifications", controller.isNotificationGranted.value, () async {
                final status = await Permission.notification.request();
                if (status.isGranted) {
                  controller.isNotificationGranted.value = true;
                }
              }),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF7043),
                    disabledBackgroundColor: Colors.white.withOpacity(0.1),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  onPressed: (controller.isBatteryOptimized.value &&
                      controller.isAutoStartEnabled.value &&
                      controller.isNotificationGranted.value)
                      ? () async {
                    Get.back();
                    await controller.onAllPermissionsDone();
                  }
                      : null,
                  child: Text(
                    "DONE",
                    style: TextStyle(
                      color: (controller.isBatteryOptimized.value &&
                          controller.isAutoStartEnabled.value &&
                          controller.isNotificationGranted.value)
                          ? Colors.white
                          : Colors.white24,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          )),
        ),
      ),
    );
  }

  Widget _settingTile(String title, bool isDone, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Icon(
          title.contains("apps")
              ? Icons.shield
              : title.contains("start")
              ? Icons.power_settings_new
              : Icons.notifications_outlined,
          color: Colors.white,
        ),
        title: Text(
          title,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
        ),
        trailing: Switch(
          value: isDone,
          onChanged: (_) => onTap(),
          activeColor: const Color(0xFF9575CD), // Purple toggle from your SS
          activeTrackColor: const Color(0xFF9575CD).withOpacity(0.3),
          inactiveThumbColor: Colors.white70,
          inactiveTrackColor: Colors.white10,
        ),
      ),
    );
  }
}