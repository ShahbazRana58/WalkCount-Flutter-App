import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../widgets/onbaord_bg.dart';
import '../../../widgets/snackbar.dart';
import 'challenge_detail.dart';
import '../navigation_controller.dart';

class ChallengesHubPage extends StatelessWidget {
  String get currentUserUid => FirebaseAuth.instance.currentUser?.uid ?? "";

  const ChallengesHubPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const OnbaordBg(path: "assets/images/analytics-bg.png"),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: GestureDetector(
              onTap: (){
                final navigationController = Get.find<NavigationController>();
                navigationController.changeIndex(0); // Switch to home tab
              },
              child: Padding(
                padding: const EdgeInsets.only(left: 10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(0.05)),
                  ),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textMain, size: 18),
                ),
              ),
            ),
            centerTitle: true,
            title: Text("Challenges".tr, style: TextStyle(color: AppColors.textMain, fontSize: 24, fontWeight: FontWeight.bold), overflow: TextOverflow.visible),
          ),
          body: StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('users').doc(currentUserUid).snapshots(),
            builder: (context, userSnapshot) {
              // Check which challenges are unlocked based on user history
              bool is14DayUnlocked = false;
              bool is21DayUnlocked = false;

              if (userSnapshot.hasData && userSnapshot.data!.exists) {
                final data = userSnapshot.data!.data() as Map<String, dynamic>;
                is14DayUnlocked = data['completed7Day'] ?? false;
                is21DayUnlocked = data['completed14Day'] ?? false;
              }

              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    Text("commit_to_your_rhythm".tr,
                        style: TextStyle(
                            color: AppColors.textMain,
                            fontSize: 26,
                            fontWeight: FontWeight.bold
                        ),
                        overflow: TextOverflow.visible
                    ),
                    Text("growth_message".tr,
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                        maxLines: 2,
                        overflow: TextOverflow.visible),
                    const SizedBox(height: 10),

                    _buildChallengeCard(context, "week_focus_challenge".tr, 7, true),
                    _buildChallengeCard(context, "steady_momentum".tr, 14, is14DayUnlocked),
                    _buildChallengeCard(context, "sustainable_change".tr, 21, is21DayUnlocked),
                    const SizedBox(height: 100),
                  ],
                ),
              );
            },
          ),
        )
      ],
    );
  }

  Widget _buildChallengeCard(BuildContext context, String title, int days, bool isUnlocked) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserUid)
          .collection('active_challenge')
          .doc('current')
          .snapshots(),
      builder: (context, snapshot) {
        bool isActive = false;
        bool isCompleted = false;
        bool isFailed = false;
        int goal = 0;
        DateTime? startDate;

        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>;
          if (data['days'] == days) {
            final status = data['status'] as String? ?? 'active';
            isActive = status == 'active';
            isCompleted = status == 'completed';
            isFailed = status == 'failed';
            goal = data['total_goal'] ?? 0;
            if (data['start_date'] != null) {
              startDate = (data['start_date'] as Timestamp).toDate();
            }
          }
        }

        return GestureDetector(
          onTap: () {
            if ((isActive || isCompleted) && startDate != null) {
              Navigator.push(context, MaterialPageRoute(builder: (context) => ChallengeDetailScreen(totalDays: days, totalStepGoal: goal, startDate: startDate!)));
            }
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 20),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: isActive ? AppColors.primaryNeon.withOpacity(0.3) : 
                       isCompleted ? Colors.green.withOpacity(0.3) : 
                       isFailed ? Colors.red.withOpacity(0.3) : 
                       Colors.white.withOpacity(0.05)
              ),
            ),
            child: Opacity(
              opacity: isUnlocked ? 1.0 : 0.5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isCompleted ? "completed".tr :
                        isFailed ? "failed".tr :
                        "active_journey".tr, 
                        style: TextStyle(
                          color: isCompleted ? Colors.greenAccent :
                          isFailed ? Colors.redAccent :
                          Colors.white,
                          fontSize: 10, 
                          fontWeight: FontWeight.bold, 
                          letterSpacing: 1.1
                        )
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: isCompleted ? Colors.green.withOpacity(0.1) :
                          isFailed ? Colors.red.withOpacity(0.1) :
                          Colors.green.withOpacity(0.1), 
                          borderRadius: BorderRadius.circular(20)
                        ),
                        child: Text(
                          "${"$days".tr} ${"days".tr}",
                          style: TextStyle(
                            color: isCompleted ? Colors.greenAccent :
                            isFailed ? Colors.redAccent :
                            Colors.greenAccent, 
                            fontSize: 12
                          )
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(title, style: const TextStyle(color: AppColors.textMain, fontSize: 20, fontWeight: FontWeight.bold), maxLines: 2, overflow: TextOverflow.visible),
                  const SizedBox(height: 8),
                  Text("build_foundation".tr, style: TextStyle(color: AppColors.textSecondary, fontSize: 13), maxLines: 2, overflow: TextOverflow.visible),
                  const SizedBox(height: 24),
                  if (isUnlocked)
                    if (isCompleted)
                      _buildCompletedState()
                    else if (isFailed)
                      _buildFailedState(context, days)
                    else if (isActive)
                      _buildProgressBar(days)
                    else
                      _buildStartButton(context, days)
                  else
                    _buildLockedState(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStartButton(BuildContext context, int days) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        onPressed: () => _showSelectionSheet(context, days),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text("start_challenge".tr, style: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.bold), maxLines: 2, overflow: TextOverflow.visible),
            SizedBox(width: 8),
            Icon(Icons.arrow_forward, size: 16, color: AppColors.textMain),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletedState() {
    return Row(
      children: [
        Icon(
          Icons.check_circle,
          color: Colors.greenAccent,
          size: 20,
        ),
        const SizedBox(width: 8),
        Text(
          "challenge_completed".tr,
          style: const TextStyle(
            color: Colors.greenAccent,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildFailedState(BuildContext context, int days) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red.withOpacity(0.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.red.withOpacity(0.3)),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        onPressed: () => _resetChallenge(context, days),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "restart_challenge".tr,
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 2,
              overflow: TextOverflow.visible,
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.refresh,
              size: 16,
              color: Colors.redAccent,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _resetChallenge(BuildContext context, int days) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(currentUserUid)
        .collection('active_challenge')
        .doc('current')
        .delete();
    
    TopSnackBar.show(
      message: "challenge_reset".tr,
      isSuccess: true,
    );
  }

  Widget _buildProgressBar(int totalDays) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text("journey_progress".tr, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            Text("active".tr, style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: 0.1, // You can calculate this based on days passed
            minHeight: 8,
            backgroundColor: Colors.white.withOpacity(0.05),
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildLockedState() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center, // Aligns items vertically in the center
      children: [
        Icon(
          Icons.lock_outline,
          color: AppColors.textSecondary.withOpacity(0.5),
          size: 18,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            "complete_previous_to_unlock".tr,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
            maxLines: 2,
            overflow: TextOverflow.visible,
          ),
        ),
      ],
    );
  }

  void _showSelectionSheet(BuildContext context, int days) {
    final TextEditingController customController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent, // Required for glass effect
      builder: (context) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20), // The glass blur
          child: Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom + 40,
              left: 24,
              right: 24,
              top: 32,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05), // Frosted tint
              borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
              border: Border.all(
                color: Colors.white.withOpacity(0.1),
                width: 1.5,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle bar at the top
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  "set_your_goal".tr,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 32),

                // Goal Tiles
                Row(
                  children: [
                    _glassTile("10k", () => customController.text = "10000"),
                    const SizedBox(width: 12),
                    _glassTile("15k", () => customController.text = "15000"),
                    const SizedBox(width: 12),
                    _glassTile("20k", () => customController.text = "20000"),
                  ],
                ),

                const SizedBox(height: 24),

                // Custom Input Field
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                  ),
                  child: TextField(
                    controller: customController,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    decoration: InputDecoration(
                      hintText: "custom_steps".tr,
                      hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                      border: InputBorder.none,
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),

                const SizedBox(height: 32),

                // Action Button
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 60),
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  onPressed: () async {
                    if (customController.text.trim().isEmpty) {
                      TopSnackBar.show(message: "please_select_goal".tr, isSuccess: false);
                      return;
                    }
                    int finalGoal = int.tryParse(customController.text) ?? 0;
                    if (finalGoal < 3000) {
                      TopSnackBar.show(message: "goal_minimum_error".tr, isSuccess: false);
                      return;
                    }

                    await FirebaseFirestore.instance
                        .collection('users')
                        .doc(currentUserUid)
                        .collection('active_challenge')
                        .doc('current')
                        .set({
                      'days': days,
                      'total_goal': finalGoal,
                      'start_date': FieldValue.serverTimestamp(),
                      'status': 'active',
                    });

                    Navigator.pop(context);
                  },
                  child: Text(
                    "begin_journey".tr.toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.1),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

// Helper for the glass selection buttons
  Widget _glassTile(String label, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 60,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Text(
            label,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ),
      ),
    );
  }
}