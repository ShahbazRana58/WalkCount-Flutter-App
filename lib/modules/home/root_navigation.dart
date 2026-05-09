import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_colors.dart';
import '../home/permission_controller.dart';
import '../home/tuturial/tuturial_controller.dart';
import '../analytics/analytics_screen.dart';
import '../history/history_screen.dart';
import 'challenges/challenge_page.dart';
import 'main_page.dart';
import 'navigation_controller.dart';

class RootNavigationPage extends StatefulWidget {
  const RootNavigationPage({super.key});

  @override
  State<RootNavigationPage> createState() => _RootNavigationPageState();
}

class _RootNavigationPageState extends State<RootNavigationPage> {
  final NavigationController navBarController = Get.put(NavigationController());
  late PermissionController permissionController;
  late TutorialController tutorialController;

  // 1. Updated Pages List (Order: Home, Analytics, Challenges, History)
  final List<Widget> _pages = [
    const MainPage(),
    const AnalyticsScreen(),
    const ChallengesHubPage(),
    const HistoryScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      permissionController = Get.put(PermissionController());
      tutorialController = Get.put(TutorialController());
      NotificationService.saveTokenToFirestore();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() => Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      body: Stack(
        children: [
          IndexedStack(
            index: navBarController.currentIndex.value,
            children: _pages,
          ),
          // The Floating Navbar
          Positioned(
            left: 50, // More inset for the capsule look
            right: 50,
            bottom: 30,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(40), // Fully rounded ends
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                child: Container(
                  height: 70,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E).withOpacity(0.8), // Darker, matte base
                    borderRadius: BorderRadius.circular(40),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.08),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildNavItem(Icons.home_outlined, 0),
                      _buildNavItem(Icons.show_chart_rounded, 1),
                      _buildNavItem(Icons.emoji_events_outlined, 2),
                      _buildNavItem(Icons.show_chart_rounded, 3),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ));
  }

  Widget _buildNavItem(IconData icon, int index) {
    final isSelected = navBarController.currentIndex.value == index;

    return Expanded(
      child: GestureDetector(
        onTap: () => navBarController.changeIndex(index),
        behavior: HitTestBehavior.opaque,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Selection Glow/Highlight behind the icon
            if (isSelected)
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withOpacity(0.12),
                      blurRadius: 25,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),

            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 28,
                  color: isSelected ? Colors.white : Colors.white.withOpacity(0.35),
                ),
                if (isSelected) ...[
                  const SizedBox(height: 4),
                  // The small pill-shaped indicator under the icon
                  Container(
                    width: 12,
                    height: 3,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}