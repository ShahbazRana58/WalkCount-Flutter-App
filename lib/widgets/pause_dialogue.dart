import 'dart:ui'; // Required for ImageFilter
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../modules/home/activeWalk/walk_session_controller.dart';

class PauseDialog extends StatelessWidget {
  final WalkSessionController controller;
  final int currentGoal;

  const PauseDialog({
    super.key,
    required this.controller,
    required this.currentGoal,
  });

  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      // The blur effect for the background
      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
      child: Dialog(
        // Set background to transparent so our Container handles the styling
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 30),
        child: Container(
          decoration: BoxDecoration(
            // Semi-transparent surface color
            color: const Color(0xFF1E1E1E).withOpacity(0.8),
            borderRadius: BorderRadius.circular(35),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "pause_dialog_title".tr,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  "pause_dialog_message".tr,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 40),

                // 1. Resume Button (Primary Neon)
                _buildDialogButton(
                  label: "btn_resume_journey".tr,
                  isPrimary: true,
                  onTap: () {
                    controller.togglePause();
                    Get.back();
                  },
                ),
                const SizedBox(height: 16),

                // 2. Adjust Goal Button (Subtle Outline/Glass)
                _buildDialogButton(
                  label: "btn_adjust_goal".tr,
                  isPrimary: false,
                  onTap: () {
                    Get.back();
                    _showGoalDialog(context);
                  },
                ),
                const SizedBox(height: 32),

                // 3. End Walk
                GestureDetector(
                  onTap: () {
                    Get.back();
                    Get.back();
                  },
                  child: Text(
                    "btn_end_walk".tr,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.4),
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDialogButton({
    required String label,
    required bool isPrimary,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 65,
        decoration: BoxDecoration(
          color: isPrimary ? const Color(0xFF00FFA3) : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(35),
          border: isPrimary ? null : Border.all(color: Colors.white.withOpacity(0.1)),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: isPrimary ? Colors.black : Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  void _showGoalDialog(BuildContext context) {
    double selectedGoal = currentGoal.toDouble();
    final String uid = FirebaseAuth.instance.currentUser?.uid ?? "";

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Dialog(
            backgroundColor: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E).withOpacity(0.9),
                borderRadius: BorderRadius.circular(35),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("goal_dialog_title".tr,
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 30),
                  Text("${selectedGoal.toInt()}",
                      style: const TextStyle(color: Color(0xFF00FFA3), fontSize: 56, fontWeight: FontWeight.bold)),
                  Text("goal_dialog_steps".tr.toUpperCase(),
                      style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12, letterSpacing: 1.5)),
                  const SizedBox(height: 20),
                  SliderTheme(
                    data: SliderThemeData(
                      trackHeight: 6,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 24),
                    ),
                    child: Slider(
                      value: selectedGoal,
                      min: 500,
                      max: 6000,
                      divisions: 22,
                      activeColor: const Color(0xFF00FFA3),
                      inactiveColor: Colors.white10,
                      onChanged: (val) => setDialogState(() => selectedGoal = val),
                    ),
                  ),
                  const SizedBox(height: 40),
                  _buildDialogButton(
                    label: "btn_set_goal".tr,
                    isPrimary: true,
                    onTap: () async {
                      int finalGoal = selectedGoal.toInt();
                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(uid)
                          .set({'daily_goal': finalGoal}, SetOptions(merge: true));
                      controller.togglePause();
                      Get.back();
                    },
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => Get.back(),
                    child: Text("btn_cancel".tr, style: TextStyle(color: Colors.white.withOpacity(0.4))),
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}