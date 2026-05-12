import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:get/get.dart';
import 'package:walkcount/widgets/onbaord_bg.dart';
import '../../../core/theme/app_colors.dart';
import '../../../widgets/snackbar.dart';
import '../activeWalk/active_walk_screen.dart';

class ChallengeDetailScreen extends StatelessWidget {
  final int totalDays;
  final int totalStepGoal;
  final DateTime startDate;
  String get currentUserUid => FirebaseAuth.instance.currentUser?.uid ?? "";

  const ChallengeDetailScreen({
    super.key,
    required this.totalDays,
    required this.totalStepGoal,
    required this.startDate,
  });

  int _calculateDailyGoal(int dayIndex) {
    double average = totalStepGoal / totalDays;
    double factor = 0.8 + (dayIndex * (0.4 / (totalDays - 1)));
    return (average * factor).round();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserUid)
          .collection('active_challenge')
          .doc('current')
          .snapshots(),
      builder: (context, challengeSnapshot) {
        // Check challenge completion/failure status
        _checkChallengeStatus(challengeSnapshot.data);
        
        return Stack(
          children: [
            const OnbaordBg(path: 'assets/images/analytics-bg.png',),
            Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                centerTitle: true,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
                  onPressed: () {
                    Get.back();
                  },
                ),
                title: Text(
                  "challenge_title".trParams({'days': '$totalDays'}),
                  style: const TextStyle(color: Colors.white, fontSize: 18),
                ),
              ),
              body: Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      itemCount: totalDays,
                      itemBuilder: (context, index) {
                        DateTime dayDate = startDate.add(Duration(days: index));
                        bool isToday = DateUtils.isSameDay(dayDate, DateTime.now());
                        bool isPast = dayDate.isBefore(DateTime.now()) && !isToday;

                        return _buildTimelineItem(dayDate, index, isToday, isPast);
                      },
                    ),
                  ),
                ],
              ),
            )
          ],
        );
      },
    );
  }

  Widget _buildTimelineItem(DateTime date, int index, bool isToday, bool isPast) {
    int dailyGoal = _calculateDailyGoal(index);
    String dateId = DateFormat('yyyy-MM-dd').format(date);

    DateTime now = DateTime.now();
    DateTime today = DateTime(now.year, now.month, now.day);
    DateTime compareDate = DateTime(date.year, date.month, date.day);

    // Corrected logic:
    bool isFuture = compareDate.isAfter(today);
    // isToday and isPast should ideally be passed in or calculated similarly:
    // bool isToday = compareDate.isAtSameMomentAs(today);
    // bool isPast = compareDate.isBefore(today);

    return IntrinsicHeight(
      child: Row(
        children: [
          // Timeline Indicator
          Column(
            children: [
              const SizedBox(height: 24), // Center the dot with the title
              Container(
                height: 12,
                width: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isToday ? AppColors.primaryNeon : (isPast ? Colors.greenAccent : Colors.white.withOpacity(0.1)),
                  boxShadow: isToday ? [
                    BoxShadow(color: AppColors.primaryNeon.withOpacity(0.5), blurRadius: 8, spreadRadius: 2)
                  ] : null,
                ),
              ),
              Expanded(
                child: index == totalDays - 1
                    ? const SizedBox()
                    : Container(width: 1, color: Colors.white.withOpacity(0.1)),
              ),
            ],
          ),
          const SizedBox(width: 24),
          // Day Card
          Expanded(
            child: GestureDetector(
              onTap: isToday ? () => Get.to(() => ActiveWalkScreen(goal: dailyGoal)) : null,
              child: Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFF121212).withOpacity(0.8), // Dark card background
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                      color: isToday ? Colors.white.withOpacity(0.1) : Colors.transparent,
                      width: 1
                  ),
                ),
                child: Opacity(
                  opacity: isFuture ? 0.4 : 1.0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateFormat('EEEE').format(date),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Foundation Day", // Subtitle from image
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.6),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          if (isToday)
                            Text(
                              "ACTIVE",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                letterSpacing: 1.2,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      StreamBuilder<DocumentSnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('users')
                            .doc(currentUserUid)
                            .collection('steps_history')
                            .doc(dateId)
                            .snapshots(),
                        builder: (context, snapshot) {
                          int currentSteps = 0;
                          if (snapshot.hasData && snapshot.data!.exists) {
                            currentSteps = snapshot.data!['steps'] ?? 0;
                          }
                          return _buildStepPill(currentSteps, dailyGoal, isFuture, isToday: isToday);
                        },
                      ),
                      const SizedBox(height: 20),
                      Text(
                        "\"Take a 5-minute deep breathing break between tasks.\"",
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontStyle: FontStyle.italic,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepPill(int current, int goal, bool isFuture, {bool isToday = false}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            Icons.directions_walk,
            size: 24,
            color: isToday ? Colors.green : Colors.green,
          ),
          const SizedBox(width: 12),
          Text(
            "${NumberFormat('#,###').format(goal)} steps goal",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _checkChallengeStatus(DocumentSnapshot? challengeSnapshot) async {
    if (challengeSnapshot == null || !challengeSnapshot.exists) return;
    
    final data = challengeSnapshot!.data() as Map<String, dynamic>;
    final status = data['status'] as String? ?? 'active';
    
    // Only check if challenge is still active
    if (status != 'active') return;
    
    final challengeDays = data['days'] as int? ?? 7;
    final challengeStartDate = (data['start_date'] as Timestamp?)?.toDate();
    
    if (challengeStartDate == null) return;
    
    final endDate = challengeStartDate.add(Duration(days: challengeDays));
    final now = DateTime.now();
    
    // Check if challenge period has ended
    if (now.isAfter(endDate)) {
      await _evaluateChallengeCompletion(challengeDays);
    }
  }
  
  Future<void> _evaluateChallengeCompletion(int challengeDays) async {
    final challengeStartDate = startDate;
    int successfulDays = 0;
    
    // Check each day of the challenge
    for (int i = 0; i < challengeDays; i++) {
      final dayDate = challengeStartDate.add(Duration(days: i));
      final dateId = DateFormat('yyyy-MM-dd').format(dayDate);
      final dailyGoal = _calculateDailyGoal(i);
      
      final daySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserUid)
          .collection('steps_history')
          .doc(dateId)
          .get();
      
      if (daySnapshot.exists) {
        final steps = daySnapshot.data()!['steps'] as int? ?? 0;
        if (steps >= dailyGoal) {
          successfulDays++;
        }
      }
    }
    
    // Determine if challenge was completed (at least 80% of days successful)
    final isCompleted = successfulDays >= (challengeDays * 0.8).ceil();
    
    // Update challenge status
    await FirebaseFirestore.instance
        .collection('users')
        .doc(currentUserUid)
        .collection('active_challenge')
        .doc('current')
        .update({
      'status': isCompleted ? 'completed' : 'failed',
      'successful_days': successfulDays,
      'end_date': FieldValue.serverTimestamp(),
    });
    
    // Update user completion flags and unlock next challenge
    if (isCompleted) {
      await _unlockNextChallenge(challengeDays);
      TopSnackBar.show(
        message: "challenge_completed".tr,
        isSuccess: true,
      );
    } else {
      TopSnackBar.show(
        message: "challenge_failed".tr,
        isSuccess: false,
      );
    }
  }
  
  Future<void> _unlockNextChallenge(int completedDays) async {
    final userRef = FirebaseFirestore.instance.collection('users').doc(currentUserUid);
    
    if (completedDays == 7) {
      await userRef.update({'completed7Day': true});
    } else if (completedDays == 14) {
      await userRef.update({'completed14Day': true});
    } else if (completedDays == 21) {
      await userRef.update({'completed21Day': true});
    }
  }
}