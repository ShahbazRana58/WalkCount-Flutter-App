import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/onbaord_bg.dart';
import '../home/navigation_controller.dart';
import 'history_controller.dart';

class HistoryScreen extends StatelessWidget {
  final bool? isFromSettings;
  const HistoryScreen({super.key, this.isFromSettings = false});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(HistoryController());
    final user = FirebaseAuth.instance.currentUser;
    return Stack(
      children: [
        const OnbaordBg(path: 'assets/images/analytics-bg.png',),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            toolbarHeight: 80,
            centerTitle: true,
            leading: GestureDetector(
              onTap: (){
                final isFromSettings = this.isFromSettings ?? false;
                if(isFromSettings){
                  Get.back();
                }else{
                  final navigationController = Get.find<NavigationController>();
                  navigationController.changeIndex(0); // Switch to home tab
                }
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
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  "history_title".tr,
                  style: const TextStyle(color: AppColors.textMain, fontSize: 28, fontWeight: FontWeight.bold),
                ),
                Text(
                  "history_subtitle".tr,
                  style: TextStyle(color: AppColors.textSecondary.withOpacity(0.7), fontSize: 14),
                ),
              ],
            ),
          ),
          body: StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasData && snapshot.data!.exists) {
                Map<String, dynamic> userData = snapshot.data!.data() as Map<String, dynamic>;
                int goal = (userData['daily_goal'] ?? 6000) as int;
                controller.dailyGoal.value = goal;
              }

              return Obx(() => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 25),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildCustomToggle(controller),
                    const SizedBox(height: 20),
                    _buildDynamicDropdowns(controller),
                    const SizedBox(height: 20),
                    _buildInsightCard(controller),
                    const SizedBox(height: 10),
                    _buildMainStats(controller),
                    const SizedBox(height: 30),
                    Text(
                      "activity_density".tr.toUpperCase(),
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.1),
                    ),
                    const SizedBox(height: 15),
                    _buildDensityView(controller),
                    const SizedBox(height: 30),
                    Text(
                      "daily_log".tr.toUpperCase(),
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.1),
                    ),
                    const SizedBox(height: 15),
                    _buildDailyLog(controller),
                    const SizedBox(height: 100),
                  ],
                ),
              ));
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCustomToggle(HistoryController controller) {
    return Container(
      height: 50,
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(15)),
      child: Row(
        children: ["Week", "Month"].map((tab) {
          bool isSelected = controller.selectedTab.value == tab;
          String localizedLabel = tab == "Week" ? "week".tr : "month".tr;
          return Expanded(
            child: GestureDetector(
              onTap: () => controller.onTabChanged(tab),
              child: Container(
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    localizedLabel,
                    style: TextStyle(
                      color: isSelected ? Colors.black : AppColors.textSecondary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDynamicDropdowns(HistoryController controller) {
    if (controller.selectedTab.value == "Week") {
      return Row(
        children: [
          Expanded(
            child: _buildModernDropdown(
              value: "week_n".trParams({'number': '${controller.selectedWeekOfMonth.value}'}),
              onTap: () => _showWeekPicker(controller),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: _buildModernDropdown(
              value: controller.monthNames[controller.selectedMonth.value - 1].tr,
              onTap: () => _showMonthPicker(controller),
            ),
          ),
        ],
      );
    } else {
      return Row(
        children: [
          Expanded(
            child: _buildModernDropdown(
              value: controller.monthNames[controller.selectedMonth.value - 1].tr,
              onTap: () => _showMonthPicker(controller),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: _buildModernDropdown(
              value: controller.selectedYear.value.toString(),
              onTap: () => _showYearPicker(controller),
            ),
          ),
        ],
      );
    }
  }

  Widget _buildModernDropdown({required String value, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.textSecondary.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(value, style: const TextStyle(color: AppColors.textMain, fontSize: 14)),
            const Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary, size: 20),
          ],
        ),
      ),
    );
  }

  void _showWeekPicker(HistoryController controller) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 20),
            Text("select_week".tr, style: const TextStyle(color: AppColors.textMain, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(Get.context!).size.height * 0.4,
              ),
              child: SingleChildScrollView(
                child: Column(
                  children: List.generate(4, (index) {
                    int week = index + 1;
                    return ListTile(
                      title: Text("week_n".trParams({'number': '$week'}), style: const TextStyle(color: AppColors.textMain)),
                      onTap: () {
                        controller.selectedWeekOfMonth.value = week;
                        controller.fetchData();
                        Get.back();
                      },
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMonthPicker(HistoryController controller) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 20),
            Text("select_month".tr, style: const TextStyle(color: AppColors.textMain, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(Get.context!).size.height * 0.4,
              ),
              child: SingleChildScrollView(
                child: Column(
                  children: List.generate(12, (index) {
                    int month = index + 1;
                    return ListTile(
                      title: Text(controller.monthNames[index].tr, style: const TextStyle(color: AppColors.textMain)),
                      onTap: () {
                        controller.selectedMonth.value = month;
                        controller.fetchData();
                        Get.back();
                      },
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showYearPicker(HistoryController controller) {
    int currentYear = DateTime.now().year;
    List<int> years = List.generate(5, (index) => currentYear - index);

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 20),
            Text("select_year".tr, style: const TextStyle(color: AppColors.textMain, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(Get.context!).size.height * 0.4,
              ),
              child: SingleChildScrollView(
                child: Column(
                  children: years.map((year) {
                    return ListTile(
                      title: Text(year.toString(), style: const TextStyle(color: AppColors.textMain)),
                      onTap: () {
                        controller.selectedYear.value = year;
                        controller.fetchData();
                        Get.back();
                      },
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightCard(HistoryController controller) {
    String insightText = _generateInsightText(controller);
    String tabLabel = controller.selectedTab.value == "Week" ? "week".tr : "month".tr;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 10), // Increased padding for SS look
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A24), // Darker background from SS
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.05)), // Subtle border
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start, // Align icon to top
        children: [
          // Updated Circle Icon to match SS color and glow
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF6E6B8F), // Muted purple from SS
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6E6B8F).withOpacity(0.3),
                  blurRadius: 15,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const Icon(Icons.auto_awesome, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4), // Align text better with icon center
                Text(
                  "insight_label".trParams({'tab': tabLabel.toUpperCase()}),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800, // Bold label
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  insightText,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8), // Slightly dimmed white
                    fontSize: 16, // Larger font size for the insight
                    height: 1.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  String _generateInsightText(HistoryController controller) {
    if (controller.isLoading.value) {
      return "loading_activity".tr;
    }

    int totalDays = controller.historyData.length;
    int activeDays = controller.activeDaysCount.value;
    double consistencyRate = totalDays > 0 ? (activeDays / totalDays) * 100 : 0;
    double avgSteps = controller.averageSteps.value;
    double goalPercentage = controller.dailyGoal.value > 0 ? (avgSteps / controller.dailyGoal.value) * 100 : 0;

    if (consistencyRate >= 80) {
      if (goalPercentage >= 80) {
        return "insight_excellent".trParams({
          'consistency': '${consistencyRate.toInt()}',
          'percentage': '${goalPercentage.toInt()}',
        });
      } else {
        return "insight_great".trParams({
          'consistency': '${consistencyRate.toInt()}',
        });
      }
    } else if (consistencyRate >= 60) {
      if (goalPercentage >= 70) {
        return "insight_good".trParams({
          'consistency': '${consistencyRate.toInt()}',
          'percentage': '${goalPercentage.toInt()}',
        });
      } else {
        return "insight_fair".trParams({
          'consistency': '${consistencyRate.toInt()}',
        });
      }
    } else if (consistencyRate >= 40) {
      return "insight_improvement".trParams({
        'consistency': '${consistencyRate.toInt()}',
      });
    } else {
      return "insight_momentum".trParams({
        'consistency': '${consistencyRate.toInt()}',
      });
    }
  }

  Widget _buildMainStats(HistoryController controller) {
    String currentTab = controller.selectedTab.value == "Week" ? "week".tr : "month".tr;
    String title = "total_label".trParams({'tab': currentTab.toUpperCase()});

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 25, horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A24), // Matching the dark card theme
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Label
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 12),

          // 2. Main Total
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                NumberFormat('#,###').format(controller.totalSteps.value),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 48, // Larger font size for prominence
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                "steps".tr,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 20,
                ),
              ),
            ],
          ),

          // 3. Subtle Divider
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Divider(color: Colors.white.withOpacity(0.1), thickness: 1),
          ),

          // 4. Sub Stats Row
          Row(
            children: [
              Expanded(
                child: _statTile(
                  "stat_average".tr.toUpperCase(),
                  "per_day".trParams({'steps': NumberFormat('#,###').format(controller.averageSteps.value.toInt())}),
                ),
              ),
              Expanded(
                child: _statTile(
                  "stat_consistent".tr.toUpperCase(),
                  "${controller.activeDaysCount.value}/${controller.historyData.length}",
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

// Updated statTile to match the specific typography of the reference image
  Widget _statTile(String label, String value) {
    // Parsing the value to separate the number from the suffix (e.g., "1,501" and "/day")
    // This assumes 'per_day' string contains a slash or space.
    List<String> parts = value.split(' ');
    String mainValue = parts[0];
    String suffix = parts.length > 1 ? parts[1] : "";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              mainValue,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (suffix.isNotEmpty) ...[
              const SizedBox(width: 4),
              Text(
                suffix,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.4),
                  fontSize: 16,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildDensityView(HistoryController controller) {
    if (controller.isLoading.value) {
      return _buildShimmerDensityView(controller.selectedTab.value == "Week");
    }

    // Define your daily goal here (replace with controller.goal.value if available)
    int dailyGoal = controller.dailyGoal.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (controller.selectedTab.value == "Week")
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) {
              int steps = controller.historyData.length > i ? controller.historyData[i] : 0;

              // Logic to determine date status
              DateTime now = DateTime.now();
              DateTime dayDate = controller.firstDayOfSelectedWeek.value?.add(Duration(days: i)) ??
                  now.subtract(Duration(days: now.weekday - 1 - i));

              bool isToday = dayDate.year == now.year && dayDate.month == now.month && dayDate.day == now.day;
              bool isFuture = dayDate.isAfter(now) && !isToday;
              bool goalMet = steps >= dailyGoal;

              String dayLabel = DateFormat('EEE').format(dayDate).substring(0, 1);

              return Column(
                children: [
                  Text(
                      dayLabel,
                      style: TextStyle(
                          color: isToday ? const Color(0xFF00FFA3) : Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold
                      )
                  ),
                  const SizedBox(height: 16),
                  _buildActivityNode(
                    steps: steps,
                    isToday: isToday,
                    isFuture: isFuture,
                    goalMet: goalMet,
                    dailyGoal: dailyGoal,
                  ),
                ],
              );
            }),
          )
        else
        // Month view would use the same node logic in a GridView
          GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12
              ),
              itemCount: controller.historyData.length,
              itemBuilder: (context, index) {
                // Calculate date for the current day in month
                DateTime now = DateTime.now();
                DateTime dayDate = DateTime(controller.selectedYear.value, controller.selectedMonth.value, index + 1);
                
                int steps = controller.historyData.length > index ? controller.historyData[index] : 0;
                
                // Logic to determine date status
                bool isToday = dayDate.year == now.year && dayDate.month == now.month && dayDate.day == now.day;
                bool isFuture = dayDate.isAfter(now) && !isToday;
                bool goalMet = steps >= dailyGoal;

                return _buildActivityNode(
                  steps: steps,
                  isToday: isToday,
                  isFuture: isFuture,
                  goalMet: goalMet,
                  dailyGoal: dailyGoal,
                );
              }
          ),
      ],
    );
  }

  Widget _buildActivityNode({
    required int steps,
    required bool isToday,
    required bool isFuture,
    required bool goalMet,
    int dailyGoal = 3000,
  }) {
    // Colors from SS
    const Color primaryGreen = Color(0xFF147E5A); // Background green
    const Color neonGreen = Color(0xFF00FFA3);    // Fire icon/Progress green
    const Color missedRed = Color(0xFFFF4D4D);    // Red for missed goal
    const Color emptyBorder = Color(0xFF2A2A2A);  // Future circle color

    if (isFuture) {
      return Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: emptyBorder, width: 2),
        ),
      );
    }

    if (isToday) {
      // Calculate dynamic progress based on actual steps
      double progress = dailyGoal > 0 ? (steps / dailyGoal).clamp(0.0, 1.0) : 0.0;
      
      return Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: CircularProgressIndicator(
              value: progress, // Dynamic progress based on actual steps
              strokeWidth: 3,
              backgroundColor: Colors.white.withOpacity(0.1),
              valueColor: const AlwaysStoppedAnimation<Color>(neonGreen),
            ),
          ),
          const Icon(Icons.local_fire_department, color: Colors.white, size: 24),
        ],
      );
    }

    return Container(
      width: 44,
      height: 44,
      decoration: const BoxDecoration(
        color: primaryGreen,
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.local_fire_department,
        color: goalMet ? neonGreen : missedRed,
        size: 24,
      ),
    );
  }

  Widget _buildShimmerDensityView(bool isWeek) {
    if (isWeek) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(7, (i) {
          return Column(
            children: [
              Shimmer.fromColors(
                baseColor: Colors.grey.withOpacity(0.3),
                highlightColor: Colors.grey.withOpacity(0.1),
                child: Container(
                  width: 20,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Shimmer.fromColors(
                baseColor: Colors.grey.withOpacity(0.3),
                highlightColor: Colors.grey.withOpacity(0.1),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          );
        }),
      );
    } else {
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 10, crossAxisSpacing: 10),
        itemCount: 35,
        itemBuilder: (context, index) {
          return Shimmer.fromColors(
            baseColor: Colors.grey.withOpacity(0.3),
            highlightColor: Colors.grey.withOpacity(0.1),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
          );
        },
      );
    }
  }

  Widget _buildDailyLog(HistoryController controller) {
    List<Map<String, dynamic>> dailyData = [];

    if (controller.selectedTab.value == "Week") {
      DateTime firstDayOfMonth = DateTime(controller.selectedYear.value, controller.selectedMonth.value, 1);
      DateTime startOfSelectedWeek = firstDayOfMonth.add(Duration(days: (controller.selectedWeekOfMonth.value - 1) * 7));

      for (int i = 0; i < 7; i++) {
        DateTime date = startOfSelectedWeek.add(Duration(days: i));
        int steps = i < controller.historyData.length ? controller.historyData[i] : 0;

        dailyData.add({
          'date': date,
          'steps': steps,
          'isToday': _isSameDay(date, DateTime.now()),
        });
      }
    } else {
      int daysInMonth = DateTime(controller.selectedYear.value, controller.selectedMonth.value + 1, 0).day;

      for (int i = 1; i <= daysInMonth; i++) {
        DateTime date = DateTime(controller.selectedYear.value, controller.selectedMonth.value, i);
        int steps = (i - 1) < controller.historyData.length ? controller.historyData[i - 1] : 0;

        dailyData.add({
          'date': date,
          'steps': steps,
          'isToday': _isSameDay(date, DateTime.now()),
        });
      }
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: dailyData.length,
      itemBuilder: (context, index) {
        var dayData = dailyData[index];
        DateTime date = dayData['date'];
        int steps = dayData['steps'];
        bool isToday = dayData['isToday'];

        return Container(
          margin: const EdgeInsets.only(bottom: 20),
          child: Row(
            children: [
              Container(width: 3, height: 35, decoration: BoxDecoration(color: steps > 7000 ? Colors.teal : Colors.grey, borderRadius: BorderRadius.circular(2))),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(DateFormat('MMM d').format(date), style: const TextStyle(color: AppColors.textMain, fontWeight: FontWeight.bold)),
                  Text(isToday ? "today_label".tr : DateFormat('EEEE').format(date), style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                ],
              ),
              const Spacer(),
              Text(NumberFormat('#,###').format(steps), style: const TextStyle(color: AppColors.textMain, fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(width: 5),
              Text("steps_upper".tr, style: const TextStyle(color: AppColors.textSecondary, fontSize: 10)),
              const SizedBox(width: 15),
              _statusBadge(steps, controller),
            ],
          ),
        );
      },
    );
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year && date1.month == date2.month && date1.day == date2.day;
  }

  Widget _densityCircle(int steps, {bool isSmall = true, String? label, bool isMonthView = false, HistoryController? controller}) {
    if (isMonthView && controller != null) {
      double progress = (steps / controller.dailyGoal.value).clamp(0.0, 1.0);

      return SizedBox(
        width: 40,
        height: 40,
        child: Stack(
          children: [
            SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                value: 1.0,
                strokeWidth: 2,
                backgroundColor: Colors.white.withOpacity(0.3),
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white.withOpacity(0.3)),
              ),
            ),
            SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 2,
                backgroundColor: Colors.transparent,
                valueColor: AlwaysStoppedAnimation<Color>(
                  steps >= controller.dailyGoal.value ? AppColors.primaryNeon : AppColors.accentPink,
                ),
              ),
            ),
            Center(
              child: Text(
                label ?? "",
                style: const TextStyle(
                  color: AppColors.textMain,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      Color bgColor = steps == 0 ? Colors.grey.withOpacity(0.2) : Colors.white.withOpacity(0.8);
      Color checkColor = steps > 0 ? AppColors.primaryNeon : Colors.transparent;
      return Container(
        width: isSmall ? 35 : 40,
        height: isSmall ? 35 : 40,
        decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
        child: Center(child: steps > 0 ? Icon(Icons.check, color: checkColor, size: isSmall ? 16 : 20) : null),
      );
    }
  }

  Widget _statusBadge(int steps, HistoryController controller) {
    double percentage = (steps / controller.dailyGoal.value) * 100;

    String statusKey;
    Color bgColor;
    Color textColor;

    if (percentage >= 100) {
      statusKey = "badge_high";
      bgColor = const Color(0xFFE8F3F1);
      textColor = Colors.teal;
    } else if (percentage >= 60) {
      statusKey = "badge_medium";
      bgColor = const Color(0xFFFFF3CD);
      textColor = Colors.orange;
    } else {
      statusKey = "badge_low";
      bgColor = const Color(0xFFFDECEC);
      textColor = Colors.red;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(8)),
      child: Text(statusKey.tr, style: TextStyle(color: textColor, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}