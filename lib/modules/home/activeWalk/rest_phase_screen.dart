import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:walkcount/modules/home/activeWalk/walk_session_controller.dart';
import 'package:walkcount/widgets/onbaord_bg.dart';
import '../../../core/theme/app_colors.dart';

class RestPhaseScreen extends StatefulWidget {
  const RestPhaseScreen({super.key});

  @override
  State<RestPhaseScreen> createState() => _RestPhaseScreenState();
}

class _RestPhaseScreenState extends State<RestPhaseScreen> {
  late WalkSessionController controller;

  @override
  void initState() {
    super.initState();
    try {
      controller = Get.find<WalkSessionController>();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.startRestTimer();
      });
    } catch (e) {
      debugPrint("RestPhaseScreen: Error finding controller - $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Matching the dark background from the screenshot
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          const OnbaordBg(),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 20),
                // Header section
                Text(
                  "Steps",
                  style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 16, fontWeight: FontWeight.w600),
                ),
                Text(
                  DateFormat('EEEE, d MMMM').format(DateTime.now()),
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 12,
                  ),
                ),
                const Spacer(flex: 1),

                // Main Content Card-like feel
                Text(
                  "rest_mindful_walk".tr,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                Text(
                  "rest_japanese_method".tr.toUpperCase(),
                  style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 11, letterSpacing: 1.5),
                ),
                const SizedBox(height: 4),
                Text(
                  "rest_phase_active".tr,
                  style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 40),

                // Timer Section
                Stack(
                  alignment: Alignment.center,
                  children: [
                    // Background track
                    SizedBox(
                      height: 220,
                      width: 220,
                      child: CircularProgressIndicator(
                        value: 1.0,
                        strokeWidth: 10,
                        color: Colors.white.withOpacity(0.05),
                      ),
                    ),
                    // Active Progress with Glow
                    Obx(() => SizedBox(
                      height: 220,
                      width: 220,
                      child: CircularProgressIndicator(
                        // Assuming 300 is your max rest time
                        value: controller.restSeconds.value / 300,
                        strokeWidth: 10,
                        strokeCap: StrokeCap.round,
                        color: const Color(0xFF00FFA3), // The vibrant green from SS
                      ),
                    )),
                    // Timer Text
                    Obx(() {
                      int mins = controller.restSeconds.value ~/ 60;
                      int secs = controller.restSeconds.value % 60;
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            "${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}",
                            style: const TextStyle(color: Colors.white, fontSize: 62, fontWeight: FontWeight.w400),
                          ),
                          Text(
                            "MINUTES LEST", // Matching the typo/style in your screenshot
                            style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 12, letterSpacing: 1.2),
                          ),
                        ],
                      );
                    }),
                  ],
                ),

                const Spacer(flex: 1),

                // Instruction Section
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 50),
                  child: Column(
                    children: [
                      const Icon(Icons.air, color: Color(0xFFE57347), size: 28), // Orange breath icon
                      const SizedBox(height: 16),
                      Text(
                        "rest_instructions".tr,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 15, height: 1.4),
                      ),
                    ],
                  ),
                ),

                const Spacer(flex: 2),

                // Buttons
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 30),
                  child: Column(
                    children: [
                      ElevatedButton(
                        onPressed: () => Get.back(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          minimumSize: const Size(double.infinity, 56),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                          elevation: 0,
                        ),
                        child: Text(
                          "btn_resume_early".tr,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () => Get.back(),
                        child: Text(
                          "btn_skip_break".tr,
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w400),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}