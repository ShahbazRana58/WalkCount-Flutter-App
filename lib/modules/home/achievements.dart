import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/gradient_wrapper.dart';

class AchievementsPage extends StatelessWidget {
  const AchievementsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return GradientWrapper(
      child: Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // Background Glow effect
          Positioned(
            top: -100,
            right: -50,
            child: Container(
              height: 300,
              width: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accentPink.withOpacity(0.05),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 60), // Space for back button
                  _buildHeader(),
                  const SizedBox(height: 40),
                  _buildHeroAchievement(),
                  const SizedBox(height: 40),
                  const Text(
                    "Your Collection",
                    style: TextStyle(
                      color: AppColors.textMain,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildAchievementGrid(),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
          _buildBackButton(context),
        ],
      ),
      ),
    );
  }

  Widget _buildHeader() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Hall of Fame",
          style: TextStyle(
            color: AppColors.textMain,
            fontSize: 32,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          "Every step is a victory.",
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildHeroAchievement() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        children: [
          // Floating animated-style icon
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.accentPink.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.stars_rounded,
              color: AppColors.accentPink,
              size: 60,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            "Pathfinder",
            style: TextStyle(
              color: AppColors.textMain,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Master of the first 50,000 steps",
            style: TextStyle(
              color: AppColors.textSecondary.withOpacity(0.7),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 25),
          // Progress toward next rank
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("RANK PROGRESS",
                  style: TextStyle(color: AppColors.textSecondary.withOpacity(0.5), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              const Text("75%", style: TextStyle(color: AppColors.accentPink, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: 0.75,
              minHeight: 6,
              backgroundColor: Colors.white.withOpacity(0.05),
              color: AppColors.accentPink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementGrid() {
    final List<Map<String, dynamic>> items = [
      {'icon': Icons.bolt, 'title': '7 Day Streak', 'unlocked': true, 'color': Colors.amberAccent},
      {'icon': Icons.timer_outlined, 'title': 'Active Hour', 'unlocked': true, 'color': Colors.lightBlueAccent},
      {'icon': Icons.location_on_outlined, 'title': 'Explorer', 'unlocked': false, 'color': AppColors.accentPink},
      {'icon': Icons.workspace_premium_outlined, 'title': 'Elite Walker', 'unlocked': false, 'color': Colors.purpleAccent},
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 1.1,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return _buildModernCard(item);
      },
    );
  }

  Widget _buildModernCard(Map<String, dynamic> item) {
    bool isUnlocked = item['unlocked'];
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isUnlocked ? AppColors.surface : AppColors.surface.withOpacity(0.4),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            item['icon'],
            color: isUnlocked ? item['color'] : Colors.white.withOpacity(0.1),
            size: 28,
          ),
          const Spacer(),
          Text(
            item['title'],
            style: TextStyle(
              color: isUnlocked ? AppColors.textMain : AppColors.textMain.withOpacity(0.2),
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isUnlocked ? "UNLOCKED" : "LOCKED",
            style: TextStyle(
              color: isUnlocked ? AppColors.accentPink : Colors.transparent,
              fontSize: 9,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackButton(BuildContext context) {
    return Positioned(
      top: 50,
      left: 20,
      child: GestureDetector(
        onTap: () => Navigator.pop(context),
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
    );
  }
}