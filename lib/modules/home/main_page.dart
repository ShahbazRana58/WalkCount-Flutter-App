import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkcount/modules/home/activeWalk/active_walk_screen.dart';
import 'package:walkcount/modules/home/notifications.dart';
import 'package:walkcount/modules/settings/manage_profile.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/gradient_wrapper.dart';
import '../settings/settings_page.dart';
import 'navigation_controller.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  final String _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  bool _isPaused = false;
  bool _showTutorial = false;
  int _tutorialStep = 0;

  @override
  void initState() {
    super.initState();
    _checkTutorialStatus();
    SharedPreferences.getInstance().then((prefs) {
      setState(() {
        _isPaused = prefs.getBool('is_tracking_paused') ?? false;
      });
      _resumeTracking();
    });
  }

  void _resumeTracking() {
    if(_isPaused){
      FlutterForegroundTask.sendDataToTask({
        'event': 'resume_tracking'
      });
      setState(() {
        _isPaused = false;
      });
      // Update SharedPreferences to reflect the resumed state
      SharedPreferences.getInstance().then((prefs) {
        prefs.setBool('is_tracking_paused', false);
      });
    }
  }

  Future<void> _checkTutorialStatus() async {
    final prefs = await SharedPreferences.getInstance();
    bool viewed = prefs.getBool('showcaseviewed') ?? false;
    if (!viewed) {
      setState(() {
        _showTutorial = true;
      });
    }
  }

  void _nextStep() {
    setState(() {
      if (_tutorialStep < 3) {
        _tutorialStep++;
      } else {
        _completeTutorial();
      }
    });
  }

  Future<void> _completeTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('showcaseviewed', true);
    setState(() {
      _showTutorial = false;
    });
  }

  Future<void> _togglePause() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _isPaused = !_isPaused);
    await prefs.setBool('is_tracking_paused', _isPaused);

    // Communicates with your background service
    FlutterForegroundTask.sendDataToTask({
      'event': _isPaused ? 'pause_tracking' : 'resume_tracking'
    });
  }

  @override
  Widget build(BuildContext context) {
    String todayDoc = DateTime.now().toIso8601String().split('T')[0];

    // Check if user is authenticated
    if (_uid.isEmpty) {
      return GradientWrapper(
        child: Scaffold(
          backgroundColor: Colors.transparent,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: AppColors.primaryNeon),
              const SizedBox(height: 20),
              Text(
                "checking_auth".tr,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
              ),
            ],
          ),
        ),
        ),
      );
    }

    return GradientWrapper(
      child: Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          SafeArea(
            top: false,
            child: StreamBuilder<DocumentSnapshot>(
              // Fetch User Profile to get the daily_goal
              stream: FirebaseFirestore.instance.collection('users').doc(_uid).snapshots(),
              builder: (context, userSnapshot) {
                // Get the goal, defaulting to 6000 if not set in Firestore
                int userGoal = 6000;
                String? profileUrl;
                if (userSnapshot.hasData && userSnapshot.data!.exists) {
                  final userData = userSnapshot.data!.data() as Map<String, dynamic>;
                  userGoal = userData['daily_goal'] ?? 6000;
                  profileUrl = userData['profileUrl'];
                }

                return StreamBuilder<DocumentSnapshot>(
                  // Fetch Today's Steps
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(_uid)
                      .collection('steps_history')
                      .doc(todayDoc)
                      .snapshots(),
                  builder: (context, stepSnapshot) {
                    int steps = 0;
                    if (stepSnapshot.hasData && stepSnapshot.data!.exists) {
                      steps = (stepSnapshot.data!.data() as Map<String, dynamic>)['steps'] ?? 0;
                    }

                    double distanceKm = (steps * 0.762) / 1000;
                    int walkTimeMin = (steps / 100).round();

                    return SingleChildScrollView(
                      padding: EdgeInsets.only(
                          left: 19,
                          right: 19,
                          top: MediaQuery.of(context).padding.top + 10,
                          bottom: 30
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 10),
                          _buildAppBar(profileUrl, userSnapshot),
                          _buildConnectivityStatus(), // Refactored internet logic
                          const SizedBox(height: 10),
                          _buildWeeklyProgressSection(userGoal),
                          const SizedBox(height: 10),
                          _buildRhythmCard(steps, userGoal),
                          const SizedBox(height: 20),
                          _buildMainStepCard(steps, userGoal), // Pass dynamic goal
                          const SizedBox(height: 20),
                          _buildStatsRow(steps, walkTimeMin, distanceKm),
                          const SizedBox(height: 30),
                          _buildChallengesSection(),
                          const SizedBox(height: 100),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (_showTutorial) _buildTutorialOverlay(),
        ],
      ),
      ),
    );
  }

  Widget _buildTutorialOverlay() {
    return GestureDetector(
      onTap: _nextStep,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        color: Colors.black.withOpacity(0.7), // Dull background color
        child: Stack(
          children: [
            // STEP 0: APP BAR
            if (_tutorialStep == 0)
              Positioned(
                top: MediaQuery.of(context).padding.top + 80,
                left: 19,
                right: 19,
                child: _tutorialCard(
                  title: "Profile & Streaks",
                  desc: "Here you can see your current level and daily walking streaks.",
                  arrowAlign: Alignment.topLeft,
                ),
              ),

            // STEP 1: WEEKLY PROGRESS
            if (_tutorialStep == 1)
              Positioned(
                top: MediaQuery.of(context).padding.top + 190,
                left: 19,
                right: 19,
                child: _tutorialCard(
                  title: "Weekly Consistency",
                  desc: "Track your progress over the last 7 days. Fire icons turn green when you hit your goal!",
                  arrowAlign: Alignment.topCenter,
                ),
              ),

            // STEP 2: RHYTHM
            if (_tutorialStep == 2)
              Positioned(
                top: MediaQuery.of(context).padding.top + 410,
                left: 19,
                right: 19,
                child: _tutorialCard(
                  title: "Your Rhythm",
                  desc: "This visualizer shows your activity pattern. Keep the glow in the green zone!",
                  arrowAlign: Alignment.topRight,
                ),
              ),

            // STEP 3: MAIN STEPS
            if (_tutorialStep == 3)
              Positioned(
                top: MediaQuery.of(context).padding.top + 550,
                left: 19,
                right: 19,
                child: _tutorialCard(
                  title: "Today's Goal",
                  desc: "Check your live step count and progress ring. Tap the ring to change your daily goal.",
                  arrowAlign: Alignment.topRight,
                ),
              ),

            // TAP TO CONTINUE INDICATOR
            Positioned(
              bottom: 110,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  "Tap anywhere to continue",
                  style: TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _tutorialCard({required String title, required String desc, required Alignment arrowAlign}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF15FFAB).withOpacity(0.5), width: 1),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 20, spreadRadius: 5)
              ]
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(color: Color(0xFF15FFAB), fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                desc,
                style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAppBar(String? profileUrl, AsyncSnapshot<DocumentSnapshot> snapshot) {
    // Extract data from snapshot
    String name = "User";
    int level = 1;
    int streak = 0;

    if (snapshot.hasData && snapshot.data!.exists) {
      final data = snapshot.data!.data() as Map<String, dynamic>;
      name = data['name'] ?? "User";
      level = data['level'] ?? 1;
      streak = data['streak_count'] ?? 0;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              // Profile Picture
              GestureDetector(
                onTap: () => Get.to(() => const ManageProfileScreen()),
                child: CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.white.withOpacity(0.1),
                  backgroundImage: profileUrl != null && profileUrl.isNotEmpty
                      ? AssetImage(profileUrl)
                      : null,
                  child: profileUrl == null || profileUrl.isEmpty
                      ? const Icon(Icons.person, color: Colors.white54, size: 26)
                      : null,
                ),
              ),
              const SizedBox(width: 16),
              // Name, Level, and Streak Column
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Hi $name,",
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        "LVL${level.toString().padLeft(2, '0')}",
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.4),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Streak Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.local_fire_department, color: Colors.orange, size: 12),
                            const SizedBox(width: 2),
                            Text(
                              "$streak",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          // Action Icons
          Row(
            children: [
              GestureDetector(
                onTap: () => Get.to(() => const NotificationsScreen()),
                child: Icon(Icons.notifications_none_rounded, color: Colors.white.withOpacity(0.8), size: 26),
              ),
              const SizedBox(width: 16),
              GestureDetector(
                onTap: () => Get.to(() => const SettingsPage()),
                child: Icon(Icons.settings_outlined, color: Colors.white.withOpacity(0.8), size: 26),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConnectivityStatus() {
    return StreamBuilder<List<ConnectivityResult>>(
      stream: Connectivity().onConnectivityChanged,
      builder: (context, snapshot) {
        bool isOffline = snapshot.hasData &&
            snapshot.data!.isNotEmpty &&
            snapshot.data!.first == ConnectivityResult.none;

        if (!isOffline) return const SizedBox.shrink();

        return Container(
          margin: const EdgeInsets.only(bottom: 20, top: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.1),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.orange.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.wifi_off_rounded, color: Colors.orange, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "offline_mode".tr,
                  style: TextStyle(
                      color: Colors.orange.shade300,
                      fontSize: 12,
                      fontWeight: FontWeight.w500
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRhythmCard(int steps, int goal) {
    const Color brandTeal = Color(0xFF15FFAB);
    const Color brandBlue = Color(0xFF3B42FF);
    const Color brandRed = Color(0xFFE94235);
    const Color textGrey = Color(0xFF4D4D4D);

    // Calculate step percentage
    double stepPercentage = goal > 0 ? (steps / goal) : 0.0;
    
    // Calculate thumb position based on step percentage
    double thumbPosition = _calculateThumbPosition(stepPercentage);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, height: 1.1),
              children: [
                TextSpan(text: '${"learning_activity_pattern".tr.split('\n')[0]} ', style: const TextStyle(color: Colors.white)),
                TextSpan(text: "learning_activity_pattern".tr.split('\n').length > 1 ? "learning_activity_pattern".tr.split('\n')[1] : '', style: const TextStyle(color: textGrey)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "take_short_walk".tr,
            style: TextStyle(color: Colors.white70, fontSize: 15, height: 1.4),
          ),
          const SizedBox(height: 20),
          Text(
            "your_rhythm".tr,
            style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.5),
          ),
          const SizedBox(height: 25),
          Stack(
            alignment: Alignment.centerLeft,
            clipBehavior: Clip.none,
            children: [
              // Ambient Floor Glow
              Positioned(
                bottom: -15,
                left: 80,
                right: 80,
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: brandTeal.withOpacity(0.2),
                        blurRadius: 40,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                ),
              ),

              // 4-Segmented Bar
              Row(
                children: [
                  _buildSegment(32, brandBlue), // 1. Blue
                  const SizedBox(width: 8),
                  Expanded(flex: 2, child: _buildSegment(double.infinity, brandTeal)), // 2. Main Green
                  const SizedBox(width: 8),
                  Expanded(
                      flex: 3,
                      child: _buildSegment(double.infinity, brandTeal, isGradient: true) // 3. Gradient Green to Dark
                  ),
                  const SizedBox(width: 8),
                  _buildSegment(35, brandRed), // 4. Red
                ],
              ),

              // Glowing Thumb (Dynamic positioning based on step percentage)
              Positioned(
                left: thumbPosition,
                child: Container(
                  height: 34,
                  width: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(color: Colors.white.withOpacity(0.6), blurRadius: 15, spreadRadius: 2),
                      BoxShadow(color: brandTeal.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 4)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  double _calculateThumbPosition(double stepPercentage) {
    // Debug print to see the actual percentage
    debugPrint('Step Percentage: $stepPercentage');
    
    // Segment boundaries based on the current layout:
    // Segment 1 (Blue): 32px
    // Gap: 8px
    // Segment 2 (Green): ~40px (flex: 2)
    // Gap: 8px  
    // Segment 3 (Gradient): ~60px (flex: 3)
    // Gap: 8px
    // Segment 4 (Red): 35px
    
    double segment1Width = 32;
    double gapWidth = 8;
    double segment2Width = 40; // Approximate width for flex: 2
    double segment3Width = 60; // Approximate width for flex: 3
    double segment4Width = 35;
    
    if (stepPercentage <= 0.60) {
      // Low segment: position within first two segments
      // Map 0-60% to positions 0 to (segment1 + gap + segment2)
      double maxLowPosition = segment1Width + gapWidth + segment2Width;
      double position = (stepPercentage / 0.60) * maxLowPosition;
      debugPrint('Low segment position: $position');
      return position;
    } else if (stepPercentage <= 1.0) {
      // Balance segment: position in the middle area (gradient segment)
      // Map 60-100% to positions after segment 2 to before segment 4
      double minBalancePosition = segment1Width + gapWidth + segment2Width + gapWidth;
      double progressInRange = (stepPercentage - 0.60) / 0.40;
      double position = minBalancePosition + (progressInRange * segment3Width);
      debugPrint('Balance segment position: $position');
      return position;
    } else {
      double position = 330;
      return position;
    }
  }

  Widget _buildSegment(double width, Color color, {bool isGradient = false}) {
    return Container(
      height: 16,
      width: width == double.infinity ? null : width,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: isGradient ? null : color,
        gradient: isGradient
            ? LinearGradient(
          colors: [
            const Color(0xFF15FFAB),
            const Color(0xFF15FFAB).withOpacity(0.4), // Fades out like the figma
          ],
        )
            : null,
      ),
    );
  }

  Widget _buildMainStepCard(int steps, int goal) {
    const Color brandTeal = Color(0xFF15FFAB);
    const Color goalGrey = Color(0xFF8E8E8E);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: "Today" and Pause Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "today_label".tr,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w600,
                ),
              ),
              GestureDetector(
                onTap: () => _showPlayPauseConfirmation(context),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.1), // Glass effect
                  ),
                  child: Icon(
                    _isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),

          // Progress Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Left side: Steps Count
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        "$steps",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 55,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "/$goal",
                        style: const TextStyle(
                          color: goalGrey,
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      // Footprints asset from your local files
                      Image.asset(
                        'assets/images/foots.png',
                        height: 22,
                        width: 22,
                        color: brandTeal,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        "STEPS TODAY",
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // Right side: Large Circular Progress
              GestureDetector(
                onTap: (){_showGoalDialog(context);},
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Inner Dark Circle
                    Container(
                      height: 100,
                      width: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.1),
                        border: Border.all(color: Colors.white10, width: 1),
                      ),
                      child: const Icon(
                        Icons.directions_walk_rounded,
                        color: Colors.white,
                        size: 45,
                      ),
                    ),
                    // Progress Ring
                    SizedBox(
                      height: 115,
                      width: 115,
                      child: CircularProgressIndicator(
                        value: (steps / goal).clamp(0.0, 1.0),
                        strokeWidth: 4,
                        strokeCap: StrokeCap.round,
                        backgroundColor: Colors.white.withOpacity(0.1),
                        valueColor: const AlwaysStoppedAnimation<Color>(brandTeal),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSmallStatCard(String label, String value, String unit, IconData icon) {
    const Color brandTeal = Color(0xFF15FFAB);
    const Color cardBg = Color(0xFF161A19); // Dark matte background

    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withOpacity(0.05),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: brandTeal),
            const SizedBox(height: 8),
            Text(
              label.tr, // Using translation key
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  unit,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

// Usage in your build method:
  Widget _buildStatsRow(int steps, int minutes, double distance) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildSmallStatCard("steps", "$steps", "", Icons.directions_walk_rounded), // Shoes icon
        _buildSmallStatCard("walk_time", "$minutes", "m", Icons.access_time_rounded),
        _buildSmallStatCard("distance", distance.toStringAsFixed(1), "km", Icons.location_on_outlined),
      ],
    );
  }

  Widget _buildWeeklyProgressSection(int dailyGoal) {
    DateTime now = DateTime.now();
    DateTime monday = now.subtract(Duration(days: now.weekday - 1));

    // Color Palette from Figma
    const Color brandGreen = Color(0xFF15FFAB); // From Screenshot 2026-05-05 at 9.12.33 PM.png
    const Color pastDayWhite = Colors.white;
    const Color futureDayDull = Color(0xFF4D4D4D); // Dull grey for future days
    const Color activeCircleBg = Color(0xFF1A4336); // Dark green background for completed days

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(7, (index) {
          DateTime dayDate = monday.add(Duration(days: index));
          String dateId = dayDate.toIso8601String().split('T')[0];
          final daysLabels = ["M", "T", "W", "T", "F", "S", "S"];

          bool isToday = dateId == now.toIso8601String().split('T')[0];
          bool isFuture = dayDate.isAfter(now);

          return StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(_uid)
                .collection('steps_history')
                .doc(dateId)
                .snapshots(),
            builder: (context, snapshot) {
              int daySteps = 0;
              if (snapshot.hasData && snapshot.data!.exists) {
                daySteps = (snapshot.data!.data() as Map<String, dynamic>)['steps'] ?? 0;
              }

              bool isGoalMet = daySteps >= dailyGoal;
              double progress = (daySteps / dailyGoal).clamp(0.0, 1.0);
              bool isPassedDay = !isToday && !isFuture;

              // Determine Label Color
              Color labelColor = pastDayWhite;
              if (isToday) labelColor = brandGreen;
              if (isFuture) labelColor = futureDayDull;

              return Column(
                children: [
                  Text(
                    daysLabels[index],
                    style: TextStyle(
                      color: labelColor,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Container(
                    height: 40,
                    width: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      // Past/Completed days have a dark green filled background
                      color: isPassedDay ? activeCircleBg : Colors.transparent,
                      // Future days have a simple thin border
                      border: isFuture
                          ? Border.all(color: futureDayDull, width: 1.5)
                          : null,
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Today's specific behavior: Progress ring + White Icon
                        if (isToday) ...[
                          SizedBox(
                            height: 40,
                            width: 40,
                            child: CircularProgressIndicator(
                              value: progress,
                              strokeWidth: 2,
                              backgroundColor: futureDayDull,
                              valueColor: const AlwaysStoppedAnimation<Color>(brandGreen),
                            ),
                          ),
                          const Icon(Icons.local_fire_department_rounded,
                              color: Colors.white, size: 22),
                        ]
                        // Past completed days: Green icon
                        else if (!isFuture && isGoalMet) ...[
                          const Icon(Icons.local_fire_department_rounded,
                              color: brandGreen, size: 22),
                        ]
                        else if (isPassedDay) ...[
                          Icon(Icons.local_fire_department_rounded,
                              color: isGoalMet ? brandGreen : Colors.red,
                              size: 22),
                        ]
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        }),
      ),
    );
  }

  Widget _buildChallengesSection() {
    final NavigationController navBarController = Get.find<NavigationController>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "discover_challenges".tr,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold
                ),
              ),
              GestureDetector(
                onTap: () => navBarController.changeIndex(2),
                child: Text(
                  "view_all".tr,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.4),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 200, // Slightly taller to accommodate the new card design
            child: ListView(
              scrollDirection: Axis.horizontal,
              // Use a bit of padding to ensure the first card aligns with your side margins
              clipBehavior: Clip.none,
              children: [
                GestureDetector(
                  onTap: () => navBarController.changeIndex(2),
                  child: _challengeCard("week_focus".tr, "week_focus_desc".tr, "BEGINNER"),
                ),
                const SizedBox(width: 16),
                GestureDetector(
                  onTap: () => navBarController.changeIndex(2),
                  child: _challengeCard("rhythm_challenge".tr, "rhythm_challenge_desc".tr, "INTERMEDIATE"),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _challengeCard(String title, String desc, String level) {
    return Container(
      width: 240, // Slightly wider for better readability
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03), // Subtle "glass" fill
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withOpacity(0.05),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Rounded Icon Container (similar to screenshot)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF4A4E69).withOpacity(0.2), // Muted purple/blue tint
              shape: BoxShape.circle,
            ),
            child: const Icon(
                Icons.waves,
                color: Color(0xFF9B5DE5), // Vibrant purple to pop against dark bg
                size: 24
            ),
          ),
          const Spacer(),
          Text(
              title,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  letterSpacing: -0.5
              )
          ),
          const SizedBox(height: 8),
          Text(
              desc,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: Colors.white.withOpacity(0.4),
                  fontSize: 13,
                  height: 1.4
              )
          ),
          const SizedBox(height: 16),
          Text(
              level.toUpperCase(),
              style: TextStyle(
                  color: Colors.white.withOpacity(0.3),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2
              )
          ),
        ],
      ),
    );
  }

  void _showGoalDialog(BuildContext context) {
    double selectedGoal = 3000;

    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20), // Stronger frosting
          child: Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 45, horizontal: 24),
              decoration: BoxDecoration(
                // Much more transparent dark grey, almost black
                color: const Color(0xFF1A1A1A).withOpacity(0.4),
                borderRadius: BorderRadius.circular(44),
                border: Border.all(
                  color: Colors.black.withOpacity(0.5), // Super faint border
                  width: 0.5,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "set_daily_goal".tr,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "goal_description".tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.35), // Very dull secondary text
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Big Bold Step Number
                  Text(
                    selectedGoal.toInt().toString().replaceAllMapped(
                        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
                            (Match m) => '${m[1]},'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 68, // Huge like the SS
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    "steps".tr.toUpperCase(),
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.3),
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.0,
                    ),
                  ),
                  const SizedBox(height: 35),

                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 10,
                      trackShape: GradientSliderTrackShape(), // Use the class above
                      thumbColor: const Color(0xFF5D7E75),
                      overlayColor: Colors.transparent,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 12,
                        elevation: 0,
                      ),
                    ),
                    child: Slider(
                      value: selectedGoal,
                      min: 500,
                      max: 6000,
                      divisions: 11,
                      activeColor: Colors.white,
                      inactiveColor: Colors.white,
                      onChanged: (val) => setDialogState(() => selectedGoal = val),
                    ),
                  ),

                  const SizedBox(height: 50),

                  // Pure White pill button
                  ElevatedButton(
                    onPressed: () async {
                      /// Update Goal in Db
                      final user = FirebaseAuth.instance.currentUser;
                      await FirebaseFirestore.instance.collection("users").doc(user!.uid).update({
                        "daily_goal": selectedGoal.toInt(),
                      });
                      Get.back();
                      Get.to(ActiveWalkScreen(goal: selectedGoal.toInt()));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      minimumSize: const Size(double.infinity, 66),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(33)),
                    ),
                    child: Text(
                      "set_goal".tr,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                  ),

                  const SizedBox(height: 15),
                  TextButton(
                    onPressed: () => Get.back(),
                    child: Text(
                      "cancel".tr,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.3),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showPlayPauseConfirmation(BuildContext context) {
    bool isResuming = _isPaused;

    showDialog(
      context: context,
      builder: (context) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20), // High-intensity glass blur
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
            decoration: BoxDecoration(
              // Dark transparent surface (matching the Goal Dialog)
              color: const Color(0xFF1A1A1A).withOpacity(0.4),
              borderRadius: BorderRadius.circular(44),
              border: Border.all(
                color: Colors.black.withOpacity(0.3),
                width: 0.5,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Glassy Icon Container
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: (isResuming ? Colors.orange : const Color(0xFF15FFAB))
                        .withOpacity(0.1),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: (isResuming ? Colors.orange : const Color(0xFF15FFAB))
                          .withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    isResuming ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    color: isResuming ? Colors.orange : const Color(0xFF15FFAB),
                    size: 40,
                  ),
                ),
                const SizedBox(height: 24),

                // Title
                Text(
                  isResuming ? "resume_tracking".tr : "pause_tracking".tr,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),

                // Description
                Text(
                  isResuming ? "resume_tracking_desc".tr : "pause_tracking_desc".tr,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.4),
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 35),

                // Action Buttons Row
                Row(
                  children: [
                    // Cancel / Glass Button
                    Expanded(
                      child: TextButton(
                        onPressed: () => Get.back(),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                            side: BorderSide(
                              color: Colors.white.withOpacity(0.1),
                              width: 1,
                            ),
                          ),
                        ),
                        child: Text(
                          "cancel".tr,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.6),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Confirm / Solid Button
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Get.back();
                          _togglePause();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white, // White pill style
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        child: Text(
                          isResuming ? "resume".tr : "pause".tr,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

}

class GradientSliderTrackShape extends SliderTrackShape with BaseSliderTrackShape {
  @override
  void paint(
      PaintingContext context,
      Offset offset, {
        required RenderBox parentBox,
        required SliderThemeData sliderTheme,
        required Animation<double> enableAnimation,
        required TextDirection textDirection,
        required Offset thumbCenter,
        Offset? secondaryOffset,
        bool isDiscrete = false,
        bool isEnabled = false,
        double additionalActiveTrackHeight = 0,
      }) {
    final Rect trackRect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );

    // This creates the exact 3-color transition from your screenshot
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFF4549FF), // Deep Blue (Left)
          Color(0xFF2FA2D7), // Light Blue (Middle)
          Color(0xFF15FFAB), // Bright Green (Right)
        ],
      ).createShader(trackRect);

    // Draw the full rounded track
    context.canvas.drawRRect(
      RRect.fromRectAndRadius(trackRect, Radius.circular(trackRect.height / 2)),
      paint,
    );
  }
}