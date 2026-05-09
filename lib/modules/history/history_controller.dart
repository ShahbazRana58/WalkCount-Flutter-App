import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class HistoryController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String _uid = FirebaseAuth.instance.currentUser?.uid ?? '';

  // View State
  var selectedTab = "Week".obs; // Week, Month, Year
  var selectedYear = DateTime.now().year.obs;
  var selectedMonth = DateTime.now().month.obs;
  var selectedWeekOfMonth = 1.obs; // For the "Week 1, Week 2" dropdown logic

  var isLoading = true.obs;

  // Data Holders
  var historyData = <int>[].obs; // Holds current steps based on view
  var totalSteps = 0.obs;
  var averageSteps = 0.0.obs;
  var activeDaysCount = 0.obs;
  var dailyGoal = 6000.obs; // Default value, will be updated from DB
  var firstDayOfSelectedWeek = Rxn<DateTime>(); // Track actual first day of selected week

  @override
  void onInit() {
    super.onInit();
    // Initialize to current date context
    selectedWeekOfMonth.value = ((DateTime.now().day - 1) / 7).floor() + 1;
    _fetchDailyGoal();
    fetchData();
  }

  Future<void> _fetchDailyGoal() async {
    try {
      var userDoc = await _db.collection('users').doc(_uid).get();
      if (userDoc.exists) {
        dailyGoal.value = (userDoc.data()?['daily_goal'] ?? 6000) as int;
      }
    } catch (e) {
      print('Error fetching daily goal: $e');
      dailyGoal.value = 6000; // Fallback to default
    }
  }

  void onTabChanged(String tab) {
    selectedTab.value = tab;
    fetchData();
  }

  // Main fetch router
  void fetchData() {
    if (selectedTab.value == "Week") {
      _fetchWeeklyHistory();
    } else if (selectedTab.value == "Month") {
      _fetchMonthlyHistory();
    } else {
      _fetchYearlyHistory();
    }
  }

  Future<void> _fetchWeeklyHistory() async {
    isLoading.value = true;
    List<int> stepsList = [];

    // Calculate start date of the selected week in the selected month
    DateTime firstDayOfMonth = DateTime(selectedYear.value, selectedMonth.value, 1);
    DateTime startOfSelectedWeek = firstDayOfMonth.add(Duration(days: (selectedWeekOfMonth.value - 1) * 7));

    // Store the first day of the selected week for display
    firstDayOfSelectedWeek.value = startOfSelectedWeek;

    for (int i = 0; i < 7; i++) {
      DateTime day = startOfSelectedWeek.add(Duration(days: i));
      stepsList.add(await _getStepsForDay(day));
    }

    historyData.value = stepsList;
    _calculateStats();
    isLoading.value = false;
  }

  Future<void> _fetchMonthlyHistory() async {
    isLoading.value = true;
    List<int> stepsList = [];
    int daysInMonth = DateTime(selectedYear.value, selectedMonth.value + 1, 0).day;

    for (int i = 1; i <= daysInMonth; i++) {
      DateTime day = DateTime(selectedYear.value, selectedMonth.value, i);
      stepsList.add(await _getStepsForDay(day));
    }

    historyData.value = stepsList;
    _calculateStats();
    isLoading.value = false;
  }

  Future<void> _fetchYearlyHistory() async {
    isLoading.value = true;
    List<int> monthlyTotals = [];

    for (int m = 1; m <= 12; m++) {
      int monthTotal = 0;
      int daysInMonth = DateTime(selectedYear.value, m + 1, 0).day;

      // For efficiency, usually you'd query a summary doc,
      // but following your current architecture:
      for (int d = 1; d <= daysInMonth; d++) {
        monthTotal += await _getStepsForDay(DateTime(selectedYear.value, m, d));
      }
      monthlyTotals.add(monthTotal);
    }

    historyData.value = monthlyTotals;
    _calculateStats();
    isLoading.value = false;
  }

  Future<int> _getStepsForDay(DateTime day) async {
    String docId = DateFormat('yyyy-MM-dd').format(day);
    var snap = await _db.collection('users').doc(_uid).collection('steps_history').doc(docId).get();
    return (snap.data()?['steps'] ?? 0) as int;
  }

  void _calculateStats() {
    if (historyData.isEmpty) {
      totalSteps.value = 0;
      averageSteps.value = 0;
      activeDaysCount.value = 0;
      return;
    }
    totalSteps.value = historyData.fold(0, (sum, item) => sum + item);
    activeDaysCount.value = historyData.where((s) => s > 0).length;
    averageSteps.value = totalSteps.value / (activeDaysCount.value > 0 ? activeDaysCount.value : 1);
  }

  // Dropdown Helpers
  List<String> get monthNames => [
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December"
  ];

  List<String> get weekOptions => ["Week 1", "Week 2", "Week 3", "Week 4", "Week 5"];

  List<String> get availableYears =>
      List.generate(5, (index) => (DateTime.now().year - index).toString());
}