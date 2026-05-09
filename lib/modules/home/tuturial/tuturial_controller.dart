import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkcount/modules/home/tuturial/tuturial1.dart';

class TutorialController extends GetxController {
  static const String _tutorialSeenKey = 'is_tuturial_seen';
  var isTutorialSeen = false.obs;

  @override
  void onInit() {
    super.onInit();
    checkTutorialStatus();
  }

  Future<void> checkTutorialStatus() async {
    final prefs = await SharedPreferences.getInstance();
    isTutorialSeen.value = prefs.getBool(_tutorialSeenKey) ?? false;
    
    // If tutorial hasn't been seen, show it
    if (!isTutorialSeen.value) {
      showTutorial();
    }
  }

  void showTutorial() {
    Get.to(
          () => const Tuturial1(),
      transition: Transition.noTransition, // Removes the sliding animation
      duration: Duration.zero,             // Ensures an instant swap
    );
  }

  Future<void> markTutorialAsSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_tutorialSeenKey, true);
    isTutorialSeen.value = true;
  }

  Future<void> resetTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tutorialSeenKey);
    isTutorialSeen.value = false;
  }
}