import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/onbaord_bg.dart';
import 'activity_chart.dart';
import 'analytics_controller.dart';
import '../home/navigation_controller.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(AnalyticsController());

    return Stack(
      children: [
        const OnbaordBg(path: 'assets/images/analytics-bg.png',),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: Text(
              "activity_title".tr,
              style: const TextStyle(color: AppColors.textMain, fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            elevation: 0,
            backgroundColor: Colors.transparent,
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
            )
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  _buildTypeToggle(controller),
                  const SizedBox(height: 25),
                  Obx(() => controller.selectedTab.value == "Week"
                      ? _buildModernDropdownRow(controller)
                      : _yearSelector(controller)),
                  const SizedBox(height: 10),
                  Obx(() => controller.selectedTab.value == "Week"
                      ? _buildWeekSelector(controller)
                      : const SizedBox()),
                  const SizedBox(height: 15),
                  Obx(() => controller.selectedTab.value != "Week"
                      ? _buildWeekTabSelector(controller)
                      : const SizedBox()),
                  const SizedBox(height: 30),
                  Obx(() => controller.isLoading.value
                      ? _buildLoadingShimmer()
                      : Container(
                    height: 300,
                    padding: const EdgeInsets.all(0),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: ReusableActivityChart(
                      data: controller.getCurrentData(),
                      viewType: controller.selectedTab.value,
                      weekStartDay: controller.selectedTab.value == "Week"
                          ? controller.firstDayOfSelectedWeek.value
                          : null,
                    ),
                  )),
                  const SizedBox(height: 30),
                  _buildActivitySummarySection(controller),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Modern Toggle with Neon effect
  Widget _buildTypeToggle(AnalyticsController controller) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            // Change color to a semi-transparent version to let the blur show
            color: AppColors.surface.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.1)), // Optional: subtle border for glass look
          ),
          child: Obx(() => Row(
            children: ["Week", "Month"].map((type) {
              bool isSelected = controller.selectedTab.value == type;
              // Localize toggle tabs: "Week" -> "week".tr, "Month" -> "month".tr
              String localizedLabel = type == "Week" ? "week".tr : "month".tr;

              return Expanded(
                child: GestureDetector(
                  onTap: () => controller.onTabChanged(type),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: isSelected ? Color(0xFF15FFAB) : Colors.transparent,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Text(
                      localizedLabel,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isSelected ? AppColors.background : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          )),
        ),
      ),
    );
  }

  // Simple Week Selector for Week tab
  Widget _buildWeekSelector(AnalyticsController controller) {
    return Obx(() {
      DateTime firstDayOfMonth = DateTime(controller.selectedYear.value, controller.selectedMonth.value, 1);
      DateTime lastDayOfMonth = DateTime(controller.selectedYear.value, controller.selectedMonth.value + 1, 0);
      int daysInMonth = lastDayOfMonth.day;
      int numberOfWeeks = (daysInMonth / 7).ceil();

      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(numberOfWeeks, (index) {
            bool isSelected = controller.selectedWeekIndex.value == index;
            return GestureDetector(
              onTap: () {
                controller.selectedWeekIndex.value = index;
                controller.fetchWeeklyData();
              },
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? Color(0xFF15FFAB).withOpacity(0.2) : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: isSelected ? Color(0xFF15FFAB) : Colors.transparent),
                ),
                // W1, W2, etc. typically remain unchanged, or use a prefix pattern
                child: Text(
                  "W${index + 1}",
                  style: TextStyle(
                    color: isSelected ? Colors.white : AppColors.textSecondary,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            );
          }),
        ),
      );
    });
  }

  // Modern Bottom Sheet Dropdown
  Widget _buildModernDropdownRow(AnalyticsController controller) {
    return Row(
      children: [
        Expanded(child: _monthSelector(controller)),
        const SizedBox(width: 15),
        Expanded(child: _yearSelector(controller)),
      ],
    );
  }

  Widget _monthSelector(AnalyticsController controller) {
    return Obx(() => GestureDetector(
      onTap: () => _showMonthPicker(controller),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: AppColors.textSecondary.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              controller.getMonthName(controller.selectedMonth.value),
              style: const TextStyle(color: AppColors.textMain, fontWeight: FontWeight.w600),
            ),
            const Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary, size: 20),
          ],
        ),
      ),
    ));
  }

  Widget _yearSelector(AnalyticsController controller) {
    return Obx(() => GestureDetector(
      onTap: () => _showYearPicker(controller),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: AppColors.textSecondary.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              controller.selectedYear.value.toString(),
              style: const TextStyle(color: AppColors.textMain, fontWeight: FontWeight.w600),
            ),
            const Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary, size: 20),
          ],
        ),
      ),
    ));
  }

  void _showMonthPicker(AnalyticsController controller) {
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
                      title: Text(controller.getMonthName(month), style: const TextStyle(color: AppColors.textMain)),
                      onTap: () {
                        controller.updateMonth(month);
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

  void _showYearPicker(AnalyticsController controller) {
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
                  children: controller.getAvailableYears().map((year) => ListTile(
                    title: Text(year, style: const TextStyle(color: AppColors.textMain)),
                    onTap: () {
                      controller.updateYear(int.parse(year));
                      Get.back();
                    },
                  )).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeekTabSelector(AnalyticsController controller) {
    return Obx(() {
      if (controller.selectedTab.value == "Month") {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(12, (index) {
              bool isSelected = controller.selectedMonthIndex.value == index;
              return GestureDetector(
                onTap: () {
                  controller.selectedMonthIndex.value = index;
                  controller.updateMonth(index + 1);
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? Color(0xFF15FFAB).withOpacity(0.2) : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: isSelected ? Color(0xFF15FFAB) : Colors.transparent),
                  ),
                  child: Text(
                    _getMonthShortName(index),
                    style: TextStyle(
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              );
            }),
          ),
        );
      } else {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(4, (index) {
            bool isSelected = controller.selectedWeekIndex.value == index;
            return GestureDetector(
              onTap: () {
                controller.selectedWeekIndex.value = index;
                controller.fetchWeeklyData();
              },
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.accentPink.withOpacity(0.2) : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: isSelected ? AppColors.accentPink : Colors.transparent),
                ),
                child: Text(
                  "W${index + 1}",
                  style: TextStyle(
                    color: isSelected ? AppColors.accentPink : AppColors.textSecondary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          }),
        );
      }
    });
  }

  String _getMonthShortName(int index) {
    const months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    return months[index].tr; // Optional: Translates the short month name keys if added to localization
  }

  Widget _buildActivitySummarySection(AnalyticsController controller) {
    return Obx(() {
      final activityLevels = controller.getActivityLevels();
      final totalDistance = controller.getTotalDistance();
      final activeDays = controller.getActiveDays();
      final totalDays = controller.getTotalDays();

      return Column(
        children: [
          _buildActivityLegend(),
          const SizedBox(height: 20),
          _buildActivitySummary(activityLevels),
          const SizedBox(height: 16),
          _buildInsightMessage(controller, activityLevels),
          const SizedBox(height: 24),
          _buildMetricCards(controller, totalDistance, activeDays, totalDays),
        ],
      );
    });
  }

  Widget _buildActivityLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _legendItem("relax_level".tr, _getActivityColor(0, 4)),
        _legendItem("low_level".tr, _getActivityColor(1, 4)),
        _legendItem("optimal_level".tr, _getActivityColor(2, 4)),
        _legendItem("high_level".tr, _getActivityColor(3, 4)),
      ],
    );
  }

  Widget _legendItem(String label, Color color) {
    return Column(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildActivitySummary(Map<String, int> activityLevels) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _activitySummaryItem("balanced".tr, activityLevels['balanced']!, Colors.green),
        _activitySummaryItem("low".tr, activityLevels['low']!, Colors.white),
        _activitySummaryItem("high".tr, activityLevels['high']!, Colors.red),
      ],
    );
  }

  Widget _activitySummaryItem(String label, int days, Color color) {
    return Column(
      children: [
        Text(
          "days_count".trParams({'count': '$days'}),
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildInsightMessage(AnalyticsController controller, Map<String, int> activityLevels) {
    String message;
    String currentTab = controller.selectedTab.value == "Week" ? "week".tr : "month".tr;

    if (activityLevels['balanced']! >= activityLevels['low']! && activityLevels['balanced']! >= activityLevels['high']!) {
      message = "insight_balanced".trParams({'tab': currentTab.toLowerCase()});
    } else if (activityLevels['high']! > activityLevels['low']!) {
      message = "insight_more_high".tr;
    } else {
      message = "insight_more_low".trParams({'tab': currentTab.toLowerCase()});
    }

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          decoration: BoxDecoration(
            // Change color to a semi-transparent version to let the blur show
            color: AppColors.surface.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.1)), // Optional: subtle border for glass look
          ),
          child: Text(
            message,
            style: const TextStyle(
              color: Color(0xFF15FFAB),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCards(AnalyticsController controller, double totalDistance, int activeDays, int totalDays) {
    return Row(
      children: [
        Expanded(
          child: _metricCard(
            "average_steps".tr,
            controller.averageSteps.value.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},'),
            Icons.directions_walk,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _metricCard(
            controller.selectedTab.value == "Week"
                ? "active_days".tr
                : controller.selectedTab.value == "Month"
                ? "active_weeks".tr
                : "active_months".tr,
            "$activeDays/$totalDays",
            Icons.calendar_today,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _metricCard(
            "total_distance".tr,
            "${totalDistance.toStringAsFixed(1)} km",
            Icons.location_on,
          ),
        ),
      ],
    );
  }

  Widget _metricCard(String label, String value, IconData icon) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 5),
          decoration: BoxDecoration(
            color: AppColors.surface.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 24,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  color: AppColors.textMain,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingShimmer() {
    return Shimmer.fromColors(
      baseColor: Colors.transparent,
      highlightColor: AppColors.surface.withOpacity(0.5),
      child: Container(
        height: 300,
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(30)),
      ),
    );
  }

  Color _getActivityColor(int intensity, int maxIntensity) {
    if (intensity == 0) {
      return Color(0xFF15FFAB).withOpacity(0.15);
    } else if (intensity == 1) {
      return Color(0xFF15FFAB).withOpacity(0.35);
    } else if (intensity == 2) {
      return Color(0xFF15FFAB).withOpacity(0.65);
    } else {
      return Color(0xFF15FFAB);
    }
  }
}