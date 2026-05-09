import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/gradient_wrapper.dart';
import '../../../widgets/snackbar.dart';
import 'challenge_detail.dart';
import '../navigation_controller.dart';

class ChallengesHubPage extends StatelessWidget {
  String get currentUserUid => FirebaseAuth.instance.currentUser?.uid ?? "";

  const ChallengesHubPage({super.key});

  @override
  Widget build(BuildContext context) {
    return GradientWrapper(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: AppColors.textMain),
            onPressed: () {
              final navigationController = Get.find<NavigationController>();
              navigationController.changeIndex(0); // Switch to home tab
            },
          ),
          centerTitle: true,
          title: Text("commit_to_your_rhythm".tr, style: TextStyle(color: AppColors.textMain, fontSize: 18, fontWeight: FontWeight.bold), overflow: TextOverflow.visible),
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
      ),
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
        int goal = 0;
        DateTime? startDate;

        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>;
          if (data['days'] == days && data['status'] == 'active') {
            isActive = true;
            goal = data['total_goal'] ?? 0;
            if (data['start_date'] != null) {
              startDate = (data['start_date'] as Timestamp).toDate();
            }
          }
        }

        return GestureDetector(
          onTap: () {
            if (isActive && startDate != null) {
              Navigator.push(context, MaterialPageRoute(builder: (context) => ChallengeDetailScreen(totalDays: days, totalStepGoal: goal, startDate: startDate!)));
            }
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 20),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: isActive ? AppColors.primaryNeon.withOpacity(0.3) : Colors.white.withOpacity(0.05)),
            ),
            child: Opacity(
              opacity: isUnlocked ? 1.0 : 0.5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("active_journey".tr, style: TextStyle(color: AppColors.primaryNeon, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                        child: Text("$days".tr + " " + "days".tr, style: const TextStyle(color: Colors.greenAccent, fontSize: 12)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(title, style: const TextStyle(color: AppColors.textMain, fontSize: 20, fontWeight: FontWeight.bold), maxLines: 2, overflow: TextOverflow.visible),
                  const SizedBox(height: 8),
                  Text("build_foundation".tr, style: TextStyle(color: AppColors.textSecondary, fontSize: 13), maxLines: 2, overflow: TextOverflow.visible),
                  const SizedBox(height: 24),
                  if (isUnlocked)
                    isActive ? _buildProgressBar(days) : _buildStartButton(context, days)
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
          backgroundColor: Colors.white.withOpacity(0.08),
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

  Widget _buildProgressBar(int totalDays) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text("journey_progress".tr, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            Text("active".tr, style: TextStyle(color: AppColors.primaryNeon, fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: 0.1, // You can calculate this based on days passed
            minHeight: 8,
            backgroundColor: Colors.white.withOpacity(0.05),
            color: AppColors.primaryNeon,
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
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 32, right: 32, top: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("set_your_goal".tr, style: TextStyle(color: AppColors.textMain, fontSize: 20, fontWeight: FontWeight.bold), overflow: TextOverflow.visible),
            const SizedBox(height: 24),
            _stepOption("ten_thousand_steps".tr, () {
              customController.text = "10000";
            }),
            _stepOption("fifteen_thousand_steps".tr, () {
              customController.text = "15000";
            }),
            _stepOption("twenty_thousand_steps".tr, () {
              customController.text = "20000";
            }),
            TextField(
              controller: customController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "custom_steps".tr,
                hintStyle: TextStyle(color: AppColors.textSecondary),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primaryNeon)),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 56),
                  backgroundColor: AppColors.primaryNeon,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              onPressed: () async {
                // Check if controller is empty
                if (customController.text.trim().isEmpty) {
                  TopSnackBar.show(
                    message: "please_select_goal".tr,
                    isSuccess: false,
                  );
                  return;
                }

                int finalGoal = int.tryParse(customController.text) ?? 0;

                // Validate minimum goal of 10,000 steps
                if (finalGoal < 3000) {
                  TopSnackBar.show(
                    message: "goal_minimum_error".tr,
                    isSuccess: false,
                  );
                  return;
                }

                await FirebaseFirestore.instance.collection('users').doc(currentUserUid).collection('active_challenge').doc('current').set({
                  'days': days,
                  'total_goal': finalGoal,
                  'start_date': FieldValue.serverTimestamp(),
                  'status': 'active',
                });

                Navigator.pop(context);
              },
              child: Text("begin_journey".tr, style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }

  Widget _stepOption(String text, VoidCallback onTap) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(text, style: const TextStyle(color: AppColors.textMain), maxLines: 2, overflow: TextOverflow.visible),
      trailing: const Icon(Icons.add_circle_outline, color: AppColors.primaryNeon),
      onTap: onTap,
    );
  }
}