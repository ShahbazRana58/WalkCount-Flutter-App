import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/gradient_wrapper.dart';
import '../../widgets/onbaord_bg.dart';
import '../home/navigation_controller.dart';
import 'history_controller.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(HistoryController());
    final user = FirebaseAuth.instance.currentUser;
    return Stack(
      children: [
        const OnbaordBg(),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            toolbarHeight: 80,
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios, color: AppColors.textMain),
              onPressed: () {
                final navigationController = Get.find<NavigationController>();
                navigationController.changeIndex(0); // Switch to home tab
              },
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
                padding: const EdgeInsets.symmetric(horizontal: 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildCustomToggle(controller),
                    const SizedBox(height: 20),
                    _buildDynamicDropdowns(controller),
                    const SizedBox(height: 20),
                    _buildInsightCard(controller),
                    const SizedBox(height: 30),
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
                    const SizedBox(height: 80),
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F3F1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const CircleAvatar(backgroundColor: Color(0xFF4A6767), child: Icon(Icons.auto_awesome, color: Colors.white, size: 18)),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "insight_label".trParams({'tab': tabLabel.toUpperCase()}),
                  style: const TextStyle(color: Color(0xFF4A6767), fontSize: 11, fontWeight: FontWeight.bold),
                ),
                Text(insightText, style: const TextStyle(color: Colors.black87, fontSize: 13, height: 1.4)),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.bold)),
        const SizedBox(height: 5),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(NumberFormat('#,###').format(controller.totalSteps.value),
                style: const TextStyle(color: AppColors.textMain, fontSize: 32, fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            Text("steps".tr, style: const TextStyle(color: AppColors.textSecondary, fontSize: 16)),
          ],
        ),
        const SizedBox(height: 25),
        Row(
          children: [
            _statTile("stat_average".tr, "per_day".trParams({'steps': '${controller.averageSteps.value.toInt()}'})),
            const SizedBox(width: 50),
            _statTile("stat_consistent".tr, "${controller.activeDaysCount.value} / ${controller.historyData.length}"),
          ],
        )
      ],
    );
  }

  Widget _buildDensityView(HistoryController controller) {
    if (controller.isLoading.value) {
      return _buildShimmerDensityView(controller.selectedTab.value == "Week");
    }

    if (controller.selectedTab.value == "Week") {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(7, (i) {
          int steps = controller.historyData.length > i ? controller.historyData[i] : 0;
          String dayLabel = "";

          if (controller.firstDayOfSelectedWeek.value != null) {
            DateTime actualDay = controller.firstDayOfSelectedWeek.value!.add(Duration(days: i));
            // Apply single first letter short day label dynamically
            dayLabel = DateFormat('EEE').format(actualDay).substring(0, 1);
          } else {
            final weekDays = ["M", "T", "W", "T", "F", "S", "S"];
            dayLabel = weekDays[i];
          }

          return Column(
            children: [
              Text(dayLabel, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
              const SizedBox(height: 8),
              _densityCircle(steps, isSmall: false),
            ],
          );
        }),
      );
    } else {
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 10, crossAxisSpacing: 10),
        itemCount: controller.historyData.length,
        itemBuilder: (context, index) => _densityCircle(
          controller.historyData[index],
          label: (index + 1).toString(),
          isMonthView: true,
          controller: controller,
        ),
      );
    }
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

  Widget _statTile(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 10, fontWeight: FontWeight.bold)),
        const SizedBox(height: 5),
        Text(value, style: const TextStyle(color: AppColors.textMain, fontSize: 18, fontWeight: FontWeight.bold)),
      ],
    );
  }
}