import 'dart:ui';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';

class ReusableActivityChart extends StatelessWidget {
  final List<int> data;
  final String viewType; // 'Week', 'Month', 'Year'
  final DateTime? weekStartDay; // Add this to know actual start day of week

  const ReusableActivityChart({
    super.key,
    required this.data,
    required this.viewType,
    this.weekStartDay, // Optional parameter
  });

  @override
  Widget build(BuildContext context) {
    // 1. Calculate dynamic MaxY for the background track
    double maxDataValue = data.isEmpty
        ? 1000
        : data.reduce((a, b) => a > b ? a : b).toDouble();

    // Add 20% headroom so bars have space at the top of the track
    // Round up to the nearest interval to prevent duplicate labels
    double interval = _calculateYAxisInterval(maxDataValue);
    double chartMaxY = ((maxDataValue * 1.2) / interval).ceil() * interval;
    chartMaxY = chartMaxY.clamp(1000, double.infinity);

    // 2. Empty state check
    if (data.every((value) => value == 0)) {
      return _buildEmptyState();
    }

    final Color trackColor = AppColors.textSecondary.withOpacity(0.08);
    final Color inactiveBarColor = AppColors.textSecondary.withOpacity(0.15);

    return ClipRect(
      child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05), // Transparency
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.center,
                maxY: chartMaxY,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => AppColors.surface,
                    tooltipRoundedRadius: 8,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      return BarTooltipItem(
                        "${rod.toY.toInt()} stp",
                        const TextStyle(color: AppColors.textMain, fontWeight: FontWeight.bold),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  // Bottom Titles (M, T, W...)
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      getTitlesWidget: (value, meta) {
                        String label = "";
                        int index = value.toInt();

                        if (viewType == "Year") {
                          const months = ["J", "F", "M", "A", "M", "J", "J", "A", "S", "O", "N", "D"];
                          if (index >= 0 && index < months.length) label = months[index];
                        } else if (viewType == "Month") {
                          const weeks = ["W1", "W2", "W3", "W4", "W5"];
                          if (index >= 0 && index < weeks.length) label = weeks[index];
                        } else {
                          // For week view, show dates instead of day names
                          if (weekStartDay != null) {
                            DateTime actualDay = weekStartDay!.add(Duration(days: index));
                            label = DateFormat('d').format(actualDay); // Show day number (1-31)
                          } else {
                            const days = ["M", "T", "W", "T", "F", "S", "S"];
                            if (index >= 0 && index < days.length) label = days[index];
                          }
                        }

                        return SideTitleWidget(
                          meta: meta,
                          space: 10,
                          child: Text(
                            label,
                            style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 10,
                                fontWeight: FontWeight.bold
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  // Left Titles (1k, 2k...) - Positioned to stick to left edge
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 20, // Reduced to minimize space
                      interval: _calculateYAxisInterval(maxDataValue),
                      getTitlesWidget: (value, meta) {
                        if (value == 0) return const SizedBox();
                        String formatted = value >= 1000 ? '${(value / 1000).toInt()}k' : value.toInt().toString();

                        return SideTitleWidget(
                          meta: meta,
                          space: 0, // Removed gap to stick to left edge
                          child: Text(
                            formatted,
                            style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.bold
                            ),
                            textAlign: TextAlign.right,
                          ),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(
                  show: false,
                ),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(data.length, (i) {
                  // For week view, use simple index positioning
                  int dayPosition = i;

                  // Determine activity level and get corresponding color
                  int activityLevel = _getActivityLevel(data[i], viewType);
                  Color barColor = _getActivityColor(activityLevel);

                  return BarChartGroupData(
                    x: dayPosition,
                    barsSpace: 12,
                    barRods: [
                      BarChartRodData(
                        toY: data[i].toDouble(),
                        gradient: LinearGradient(
                          colors: [
                            barColor.withOpacity(0.7), // Bottom color
                            barColor,                  // Top color (vibrant)
                          ],
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                        rodStackItems: [
                          BarChartRodStackItem(0, data[i].toDouble(), barColor,
                            // Note: Some versions of fl_chart use shadow on the rod itself
                          ),
                        ],
                        color: activityLevel == 3 ? null : barColor,
                        width: viewType == "Month" ? 35 : 20, // Wider bars for month chart
                        borderRadius: BorderRadius.circular(20),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: chartMaxY,
                          color: trackColor,
                        ),
                      )
                    ],
                  );
                }),
              ),
            ),
          ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.directions_walk_outlined, size: 48, color: AppColors.textSecondary.withOpacity(0.3)),
          const SizedBox(height: 12),
          Text("No activity for this ${viewType.toLowerCase()}",
              style: TextStyle(color: AppColors.textSecondary.withOpacity(0.7), fontSize: 14)),
        ],
      ),
    );
  }

  double _calculateYAxisInterval(double maxVal) {
    if (maxVal <= 1000) return 200;
    if (maxVal <= 2000) return 500;
    if (maxVal <= 5000) return 1000;
    if (maxVal <= 10000) return 2000;
    if (maxVal <= 20000) return 4000;
    return 5000;
  }

  // Determine activity level based on step count and view type
  int _getActivityLevel(int steps, String viewType) {
    if (steps == 0) return 0; // Relax
    
    int lowThreshold, highThreshold;
    if (viewType == "Week") {
      lowThreshold = 5000;
      highThreshold = 10000;
    } else if (viewType == "Month") {
      lowThreshold = 35000; // 5k * 7 days
      highThreshold = 70000; // 10k * 7 days
    } else { // Year
      lowThreshold = 150000; // 5k * 30 days
      highThreshold = 300000; // 10k * 30 days
    }
    
    if (steps < lowThreshold) {
      return 1; // Low
    } else if (steps > highThreshold) {
      return 3; // High
    } else {
      return 2; // Optimal
    }
  }

  // Get color based on activity level
  Color _getActivityColor(int activityLevel) {
    switch (activityLevel) {
      case 0: // Relax
        return Color(0xFF15FFAB).withOpacity(0.15);
      case 1: // Low
        return Color(0xFF15FFAB).withOpacity(0.35);
      case 2: // Optimal
        return Color(0xFF15FFAB).withOpacity(0.65);
      case 3: // High
        return Color(0xFF15FFAB);
      default:
        return Color(0xFF15FFAB).withOpacity(0.3);
    }
  }
}