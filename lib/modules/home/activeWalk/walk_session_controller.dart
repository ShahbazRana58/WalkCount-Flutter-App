import 'dart:async';
import 'package:get/get.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:walkcount/modules/home/activeWalk/rest_phase_screen.dart';

class WalkSessionController extends GetxController {
  var isPaused = false.obs;

  // Walk Phase (10 mins = 600 seconds)
  var walkSeconds = 0.obs;
  Timer? _walkTimer;

  // Rest Phase (5 mins = 300 seconds)
  var restSeconds = 300.obs;
  Timer? _restTimer;

  void startWalkTimer() {
    isPaused.value = false;
    _walkTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!isPaused.value) {
        walkSeconds.value++;
        if (walkSeconds.value >= 600) { // 10 mins reached
          timer.cancel();
          Get.to(() => const RestPhaseScreen());
        }
      }
    });
  }

  void startRestTimer() {
    print("Starting rest timer...");
    // Reset rest seconds to 5 minutes (300 seconds) when starting rest phase
    restSeconds.value = 300;
    print("Rest seconds reset to: ${restSeconds.value}");
    
    // Cancel any existing rest timer to avoid multiple timers
    _restTimer?.cancel();
    
    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (restSeconds.value > 0) {
        restSeconds.value--;
        if (restSeconds.value % 10 == 0) { // Print every 10 seconds to avoid spam
          print("Rest timer: ${restSeconds.value} seconds remaining");
        }
      } else {
        print("Rest timer completed!");
        timer.cancel();
        Get.back(); // Return to active walk or home
      }
    });
    print("Rest timer started successfully");
  }

  void togglePause() {
    isPaused.value = !isPaused.value;
    
    // Communicate with background step tracking service
    FlutterForegroundTask.sendDataToTask({
      'event': isPaused.value ? 'pause_tracking' : 'resume_tracking'
    });
  }

  @override
  void onClose() {
    _walkTimer?.cancel();
    _restTimer?.cancel();
    super.onClose();
  }
}