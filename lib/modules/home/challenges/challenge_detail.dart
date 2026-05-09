import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/gradient_wrapper.dart';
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
    return GradientWrapper(
      child: Scaffold(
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
      ),
    );
  }

  Widget _buildTimelineItem(DateTime date, int index, bool isToday, bool isPast) {
    int dailyGoal = _calculateDailyGoal(index);
    String dateId = DateFormat('yyyy-MM-dd').format(date);
    bool isFuture = date.isAfter(DateTime.now());

    return IntrinsicHeight(
      child: Row(
        children: [
          Column(
            children: [
              const SizedBox(height: 10),
              Icon(
                  isPast ? Icons.check_circle :
                  isToday ? Icons.radio_button_checked :
                  Icons.circle,
                  size: 14,
                  color: isToday ? AppColors.primaryNeon :
                  isPast ? Colors.greenAccent :
                  Colors.grey.withOpacity(0.3)
              ),
              Expanded(child: index == totalDays - 1 ? const SizedBox() : Container(width: 1, color: Colors.white.withOpacity(0.1))),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: GestureDetector(
              onTap: isToday ? () {
                Get.to(() => ActiveWalkScreen(goal: dailyGoal));
              } : null,
              child: Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isFuture ?
                  AppColors.surface.withOpacity(0.3) :
                  isToday ?
                  AppColors.primaryNeon.withOpacity(0.1) :
                  AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: isToday ? Border.all(color: AppColors.primaryNeon.withOpacity(0.3), width: 1.5) : null,
                  boxShadow: isToday ? [
                    BoxShadow(
                      color: AppColors.primaryNeon.withOpacity(0.2),
                      blurRadius: 8,
                      spreadRadius: 1,
                    )
                  ] : null,
                ),
                child: Opacity(
                  opacity: isFuture ? 0.5 : 1.0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                              DateFormat('EEEE').format(date).tr,
                              style: TextStyle(
                                  color: isFuture ?
                                  Colors.white.withOpacity(0.5) :
                                  Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16
                              )
                          ),
                          if (isToday) _buildStatusBadge("badge_active".tr),
                        ],
                      ),
                      const SizedBox(height: 16),
                      StreamBuilder<DocumentSnapshot>(
                        stream: FirebaseFirestore.instance.collection('users').doc(currentUserUid).collection('steps_history').doc(dateId).snapshots(),
                        builder: (context, snapshot) {
                          int currentSteps = 0;
                          if (snapshot.hasData && snapshot.data!.exists) {
                            currentSteps = snapshot.data!['steps'] ?? 0;
                          }
                          return _buildStepPill(currentSteps, dailyGoal, isFuture, isToday: isToday);
                        },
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

  Widget _buildStatusBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(text, style: const TextStyle(color: Colors.greenAccent, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildStepPill(int current, int goal, bool isFuture, {bool isToday = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isFuture ?
        Colors.white.withOpacity(0.01) :
        isToday ?
        AppColors.primaryNeon.withOpacity(0.15) :
        Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(12),
        border: isToday ? Border.all(color: AppColors.primaryNeon.withOpacity(0.3), width: 1) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
              Icons.directions_walk,
              size: 14,
              color: isFuture ?
              AppColors.textSecondary.withOpacity(0.3) :
              AppColors.textSecondary
          ),
          const SizedBox(width: 8),
          Text(
              "challenge_steps_count".trParams({
                'current': NumberFormat('#,###').format(current),
                'goal': NumberFormat('#,###').format(goal),
              }),
              style: TextStyle(
                  color: isFuture ?
                  Colors.white.withOpacity(0.3) :
                  Colors.white,
                  fontSize: 13
              )
          ),
        ],
      ),
    );
  }
}