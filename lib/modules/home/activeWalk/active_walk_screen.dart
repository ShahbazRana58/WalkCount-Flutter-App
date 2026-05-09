import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:walkcount/modules/home/activeWalk/walk_session_controller.dart';
import 'package:walkcount/widgets/onbaord_bg.dart';
import 'package:walkcount/widgets/pause_dialogue.dart';

class ActiveWalkScreen extends StatelessWidget {
  final int goal;
  const ActiveWalkScreen({super.key, required this.goal});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(WalkSessionController());
    controller.startWalkTimer();

    return Stack(
      children: [
        const OnbaordBg(),
        Scaffold(
          extendBodyBehindAppBar: true,
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(FirebaseAuth.instance.currentUser?.uid)
                  .collection('steps_history')
                  .doc(DateTime.now().toIso8601String().split('T')[0])
                  .snapshots(),
              builder: (context, snapshot) {
                int steps = 0;
                if (snapshot.hasData && snapshot.data!.exists) {
                  steps = snapshot.data!['steps'] ?? 0;
                }
                double distanceKm = (steps * 0.762) / 1000;
                int walkTimeMin = (steps / 100).round();
                double progress = (steps / goal).clamp(0.0, 1.0);

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      _buildAppBar(),
                      const Spacer(),
                      _buildCircularProgress(progress, steps),
                      const Spacer(),
                      Row(
                        children: [
                          Expanded(child: _statBox("walk_time_value".trParams({'min': '$walkTimeMin'}), "walk_stat_time".tr, Icons.access_time_rounded)),
                          const SizedBox(width: 16),
                          Expanded(child: _statBox("walk_distance_value".trParams({'km': distanceKm.toStringAsFixed(1)}), "walk_stat_distance".tr, Icons.location_on_rounded)),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _phaseCard(controller),
                      const Spacer(),
                      _buildPauseButton(controller),
                      const SizedBox(height: 20),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAppBar() {
    return Column(
      children: [
        Text("walk_screen_title".tr, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text("Friday, 8 October", style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 14)), // You can localize this date later
      ],
    );
  }

  Widget _buildCircularProgress(double progress, int steps) {
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background Track
          SizedBox(
            height: 280,
            width: 280,
            child: CircularProgressIndicator(
              value: 1, // Static background track appearance
              strokeWidth: 14,
              color: Colors.white.withOpacity(0.05),
            ),
          ),
          // Actual Progress with Glow
          SizedBox(
            height: 280,
            width: 280,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: progress),
              duration: const Duration(milliseconds: 1500),
              builder: (context, value, child) => CircularProgressIndicator(
                value: value,
                strokeWidth: 14,
                strokeCap: StrokeCap.round,
                color: const Color(0xFF00FFA3), // Neon Green from design
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("walk_steps_today".tr.toUpperCase(), style: const TextStyle(color: Color(0xFF00FFA3), fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              const SizedBox(height: 8),
              Text("$steps", style: const TextStyle(color: Colors.white, fontSize: 64, fontWeight: FontWeight.bold)),
              Text("$goal", style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 24, fontWeight: FontWeight.w500)),
            ],
          )
        ],
      ),
    );
  }

  Widget _statBox(String val, String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03), // Subtle Glassmorphism
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFFE57D58), size: 24), // Orange accent from Figma
          const SizedBox(height: 12),
          Text(val, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          Text(label, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13)),
        ],
      ),
    );
  }

  Widget _phaseCard(WalkSessionController controller) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.energy_savings_leaf_rounded, color: Color(0xFF00FFA3), size: 20),
              const SizedBox(width: 8),
              Text("walk_phase_title".tr, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
              const Spacer(),
              Obx(() => Text("${(controller.walkSeconds.value / 900 * 100).toInt()}%", style: const TextStyle(color: Colors.white))),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Obx(() => LinearProgressIndicator(
              value: controller.walkSeconds.value / 900,
              minHeight: 8,
              color: Colors.white,
              backgroundColor: Colors.white.withOpacity(0.1),
            )),
          ),
          const SizedBox(height: 12),
          Text("walk_phase_desc".tr, style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildPauseButton(WalkSessionController controller) {
    return Obx(() => OutlinedButton.icon(
      onPressed: () {
        controller.togglePause();
        Get.dialog(PauseDialog(controller: controller, currentGoal: goal), barrierDismissible: false);
      },
      icon: Icon(controller.isPaused.value ? Icons.play_arrow : Icons.pause, size: 28),
      label: Text(controller.isPaused.value ? "btn_resume".tr : "btn_pause".tr, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: BorderSide(color: Colors.white.withOpacity(0.2)),
        minimumSize: const Size(double.infinity, 70),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(35)),
      ),
    ));
  }
}