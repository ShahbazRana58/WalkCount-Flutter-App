import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class AnalyticsController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String _uid = FirebaseAuth.instance.currentUser?.uid ?? '';

  var selectedTab = "Week".obs; // Week, Month, Year
  var selectedMonth = DateTime.now().month.obs;
  var selectedYear = DateTime.now().year.obs;
  var selectedWeekIndex = 0.obs;

  var isLoading = true.obs;
  var weeklySteps = <int>[0, 0, 0, 0, 0, 0, 0].obs;
  var monthlySteps = <int>[].obs;
  var monthlyWeeklySteps = <int>[0, 0, 0, 0, 0].obs; // For weekly data in monthly view
  var yearlySteps = <int>[0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0].obs; // 12 months for year view
  var averageSteps = 0.0.obs;

  // Dropdown state
  var showMonthDropdown = false.obs;
  var showYearDropdown = false.obs;
  var selectedMonthIndex = 0.obs; // For month selector in monthly view
  
  // Store the first day of the selected week for chart display
  var firstDayOfSelectedWeek = Rxn<DateTime>();

  @override
  void onInit() {
    super.onInit();
    
    // Set current month index (0-based)
    selectedMonthIndex.value = DateTime.now().month - 1;
    
    // Calculate current week of the month
    DateTime now = DateTime.now();
    DateTime firstDayOfMonth = DateTime(now.year, now.month, 1);
    int currentWeek = (now.difference(firstDayOfMonth).inDays / 7).floor();
    selectedWeekIndex.value = currentWeek.clamp(0, 3); // Clamp to 0-3 for 4 weeks
    
    fetchWeeklyData();
  }

  void onTabChanged(String tab) {
    selectedTab.value = tab;
    if (tab == "Week") {
      fetchWeeklyData();
    } else if (tab == "Month") {
      fetchMonthlyData();
    } else if (tab == "Year") {
      fetchYearlyData();
    }
  }

  void fetchWeeklyData() async {
    isLoading.value = true;

    // Get the first day of the selected month
    DateTime firstDayOfMonth = DateTime(selectedYear.value, selectedMonth.value, 1);
    
    // Find the first Monday of the month
    DateTime firstMonday = firstDayOfMonth;
    while (firstMonday.weekday != DateTime.monday) {
      firstMonday = firstMonday.subtract(const Duration(days: 1));
    }
    
    // Calculate the Monday of the selected week
    DateTime mondayOfSelectedWeek = firstMonday.add(Duration(days: selectedWeekIndex.value * 7));

    // Find the actual first day of the selected week
    DateTime firstDayOfSelectedWeek = mondayOfSelectedWeek;
    while (firstDayOfSelectedWeek.month != selectedMonth.value) {
      firstDayOfSelectedWeek = firstDayOfSelectedWeek.add(const Duration(days: 1));
    }

    // Store the first day of the selected week for chart display
    this.firstDayOfSelectedWeek.value = firstDayOfSelectedWeek;

    List<int> steps = [];

    for (int i = 0; i < 7; i++) {
      DateTime day = firstDayOfSelectedWeek.add(Duration(days: i));
      String docId = DateFormat('yyyy-MM-dd').format(day);

      var snap = await _db.collection('users').doc(_uid).collection('steps_history').doc(docId).get();
      Map<String, dynamic>? data = snap.data() as Map<String, dynamic>?;
      int stepCount = data?['steps'] ?? 0;
      steps.add(stepCount);
      
      // Debug logging
      print("Week ${this.selectedWeekIndex.value}, Day ${day.day} (${DateFormat('EEE').format(day)}): $stepCount steps");
    }

    weeklySteps.value = steps;
    calculateAverage(steps, countOnlyNonZero: true);
    isLoading.value = false;
  }

  void fetchMonthlyData() async {
    isLoading.value = true;

    // Calculate the actual number of weeks in this month
    DateTime firstDayOfMonth = DateTime(selectedYear.value, selectedMonth.value, 1);
    DateTime lastDayOfMonth = DateTime(selectedYear.value, selectedMonth.value + 1, 0);
    int daysInMonth = lastDayOfMonth.day;
    int numberOfWeeks = (daysInMonth / 7).ceil();
    
    // Fetch weekly data for the selected month
    List<int> weeklyData = [];
    
    for (int week = 0; week < numberOfWeeks; week++) {
      DateTime startOfWeek = firstDayOfMonth.add(Duration(days: week * 7));
      
      num weekTotal = 0;
      for (int day = 0; day < 7; day++) {
        DateTime currentDay = startOfWeek.add(Duration(days: day));
        
        // Only count days that are within the selected month
        if (currentDay.month == selectedMonth.value && currentDay.year == selectedYear.value) {
          String docId = DateFormat('yyyy-MM-dd').format(currentDay);
          var snap = await _db.collection('users').doc(_uid).collection('steps_history').doc(docId).get();
          Map<String, dynamic>? data = snap.data() as Map<String, dynamic>?;
          weekTotal += data?['steps'] ?? 0;
        }
      }
      weeklyData.add(weekTotal.toInt());
    }

    // Pad with zeros if less than 5 weeks to maintain chart consistency
    while (weeklyData.length < 5) {
      weeklyData.add(0);
    }

    monthlyWeeklySteps.value = weeklyData;
    calculateAverage(weeklyData, countOnlyNonZero: true);
    isLoading.value = false;
  }

  void fetchYearlyData() async {
    isLoading.value = true;

    List<int> steps = [];

    for (int i = 1; i <= 12; i++) {
      DateTime firstDayOfMonth = DateTime(selectedYear.value, i, 1);
      DateTime lastDayOfMonth = DateTime(selectedYear.value, i + 1, 0);
      num monthTotal = 0;
      
      // Iterate through each day of the month and fetch by document ID
      for (int day = 1; day <= lastDayOfMonth.day; day++) {
        DateTime currentDay = DateTime(selectedYear.value, i, day);
        String docId = DateFormat('yyyy-MM-dd').format(currentDay);
        
        try {
          var snap = await _db.collection('users').doc(_uid).collection('steps_history').doc(docId).get();
          Map<String, dynamic>? data = snap.data() as Map<String, dynamic>?;
          monthTotal += data?['steps'] ?? 0;
        } catch (e) {
          monthTotal += 0;
        }
      }
      steps.add(monthTotal.toInt());
    }

    yearlySteps.value = steps;
    calculateAverage(steps, countOnlyNonZero: true);
    isLoading.value = false;
  }

  Future<void> _fetchYearlyDataFallback() async {
    List<int> steps = [];
    for (int i = 1; i <= 12; i++) {
      DateTime lastDayOfMonth = DateTime(selectedYear.value, i + 1, 0);
      num monthTotal = 0;
      
      for (int day = 1; day <= lastDayOfMonth.day; day++) {
        DateTime currentDay = DateTime(selectedYear.value, i, day);
        String docId = DateFormat('yyyy-MM-dd').format(currentDay);
        try {
          var snap = await _db.collection('users').doc(_uid).collection('steps_history').doc(docId).get();
          Map<String, dynamic>? data = snap.data() as Map<String, dynamic>?;
          monthTotal += data?['steps'] ?? 0;
        } catch (e) {
          monthTotal += 0;
        }
      }
      steps.add(monthTotal.toInt());
    }
    
    yearlySteps.value = steps;
    calculateAverage(steps, countOnlyNonZero: true);
  }

  void calculateAverage(List<int> steps, {bool countOnlyNonZero = false}) {
    if (steps.isEmpty || steps.length == 0) {
      averageSteps.value = 0.0;
      return;
    }
    
    try {
      int total = steps.reduce((a, b) => a + b);
      int divisor = countOnlyNonZero ? steps.where((s) => s > 0).length : steps.length;
      averageSteps.value = divisor > 0 ? total / divisor : 0.0;
    } catch (e) {
      averageSteps.value = 0.0;
    }
  }

  List<int> getCurrentData() {
    switch (selectedTab.value) {
      case "Week":
        return weeklySteps;
      case "Month":
        return monthlyWeeklySteps;
      case "Year":
        return yearlySteps;
      default:
        return weeklySteps;
    }
  }

  String getMonthName(int month) {
    const months = [
      "January", "February", "March", "April", "May", "June",
      "July", "August", "September", "October", "November", "December"
    ];
    return months[month - 1];
  }

  List<String> getAvailableYears() {
    int currentYear = DateTime.now().year;
    return List.generate(5, (index) => (currentYear - index).toString());
  }

  void updateMonth(int month) {
    selectedMonth.value = month;
    onTabChanged(selectedTab.value);
  }

  void updateYear(int year) {
    selectedYear.value = year;
    onTabChanged(selectedTab.value);
  }

  // Calculate activity levels based on step data
  Map<String, int> getActivityLevels() {
    List<int> data = getCurrentData();
    int balanced = 0;
    int low = 0;
    int high = 0;
    
    // Define thresholds based on view type
    int lowThreshold, highThreshold;
    if (selectedTab.value == "Week") {
      lowThreshold = 5000;
      highThreshold = 10000;
    } else if (selectedTab.value == "Month") {
      lowThreshold = 35000; // 5k * 7 days
      highThreshold = 70000; // 10k * 7 days
    } else { // Year
      lowThreshold = 150000; // 5k * 30 days
      highThreshold = 300000; // 10k * 30 days
    }
    
    for (int steps in data) {
      if (steps == 0) continue;
      
      if (steps < lowThreshold) {
        low++;
      } else if (steps > highThreshold) {
        high++;
      } else {
        balanced++;
      }
    }
    
    return {
      'balanced': balanced,
      'low': low,
      'high': high,
    };
  }

  // Calculate total distance (assuming average step length of 0.762 meters)
  double getTotalDistance() {
    List<int> data = getCurrentData();
    int totalSteps = data.reduce((a, b) => a + b);
    // Convert steps to kilometers (0.762 meters per step)
    return (totalSteps * 0.762) / 1000;
  }

  // Get active periods count (days, weeks, or months based on view)
  int getActiveDays() {
    List<int> data = getCurrentData();
    String label = selectedTab.value == "Week" ? "days" : 
                   selectedTab.value == "Month" ? "weeks" : "months";
    return data.where((steps) => steps > 0).length;
  }

  // Get total periods
  int getTotalDays() {
    List<int> data = getCurrentData();
    // Filter out padded zeros for month view
    if (selectedTab.value == "Month") {
      return data.where((steps) => steps != 0).length;
    }
    return data.length;
  }
}