import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GoalService {
  static final GoalService _instance = GoalService._internal();
  factory GoalService() => _instance;
  GoalService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get currentUserId => _auth.currentUser?.uid ?? "";

  /// Updates the daily goal in both Firestore and local cache
  /// This ensures StepTrackerProvider gets the updated goal immediately
  Future<void> updateDailyGoal(int goal) async {
    if (currentUserId.isEmpty) {
      throw Exception("No authenticated user found");
    }

    // Update Firestore
    await _firestore.collection('users').doc(currentUserId).set({
      'daily_goal': goal,
    }, SetOptions(merge: true));

    // Update cache so StepTrackerProvider gets the new goal immediately
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('cached_daily_goal', goal);
  }

  /// Gets the current daily goal from cache or Firestore
  Future<int> getCurrentDailyGoal() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Try cache first
    int? cachedGoal = prefs.getInt('cached_daily_goal');
    if (cachedGoal != null) {
      return cachedGoal;
    }

    // If not in cache, fetch from Firestore
    try {
      final doc = await _firestore.collection('users').doc(currentUserId).get();
      if (doc.exists && doc.data()!.containsKey('daily_goal')) {
        int goal = doc.data()!['daily_goal'] ?? 6000;
        await prefs.setInt('cached_daily_goal', goal);
        return goal;
      }
    } catch (e) {
      // Return default if fetch fails
    }

    // Set default if never cached before
    await prefs.setInt('cached_daily_goal', 6000);
    return 6000;
  }
}
