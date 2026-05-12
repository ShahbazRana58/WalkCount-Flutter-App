import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkcount/modules/auth/splash_with_buttons.dart';
import 'package:walkcount/modules/home/root_navigation.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/onbaord_bg.dart';
import '../onboarding/welcome.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState(){
    super.initState();

    // 1. Setup Animation
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();

    // 2. Initialize Routing Logic
    _checkAuthAndNavigate();
  }

  Future<void> updateLastLoginTime() async {
    final User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'last_login': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true)) // Use merge: true to avoid overwriting other data
        .timeout(const Duration(seconds: 3), onTimeout: () {
          throw TimeoutException('Firestore timeout updating last login', Duration(seconds: 3));
        });
        print("Last login time updated for user: ${user.uid}");
      } on TimeoutException catch (e) {
        print("Timeout updating last login: $e");
        // Continue without blocking - app will still proceed to home
      } catch (e) {
        print("Failed to update last login: $e");
        // Continue without blocking - app will still proceed to home
      }
    }
  }

  Future<void> _applySavedLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLang = prefs.getString('language_code');
      if (savedLang != null && savedLang.isNotEmpty) {
        Locale targetLocale;
        switch (savedLang) {
          case 'en':
            targetLocale = const Locale('en', 'US');
            break;
          case 'de':
            targetLocale = const Locale('de', 'DE');
            break;
          case 'fr':
            targetLocale = const Locale('fr', 'FR');
            break;
          default:
            targetLocale = const Locale('en', 'US');
        }
        
        if (Get.locale != targetLocale) {
          Get.updateLocale(targetLocale);
        }
      }
    } catch (e) {
      debugPrint("Error applying saved language: $e");
    }
  }

  Future<void> _checkAuthAndNavigate() async {
    // Wait for animation
    await Future.delayed(const Duration(seconds: 2));
    await NotificationService().initialize();
    
    // Apply saved language before navigation
    await _applySavedLanguage();
    
    // 1. Get the current user
    User? user = FirebaseAuth.instance.currentUser;

    // 2. If no user is logged in, send directly to Login
    if (user == null) {
      Get.offAll(() => const SplashWithButtons());
      return; // Stop execution here
    }

    try {
      // 3. If user exists, check their profile status in Firestore with timeout
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get()
          .timeout(const Duration(seconds: 5), onTimeout: () {
            throw TimeoutException('Firestore connection timeout', Duration(seconds: 5));
          });

      if (userDoc.exists) {
        final userData = userDoc.data() as Map<String, dynamic>;

        // Check for deleted account status
        if (userData['isDeleted'] ?? false) {
          await FirebaseAuth.instance.signOut();
          Get.offAll(() => const SplashWithButtons());
          return;
        }
        await updateLastLoginTime();
        bool isSetupComplete = userData['setupComplete'] ?? false;

        if (isSetupComplete) {
          Get.offAll(() => RootNavigationPage());
        } else {
          Get.offAll(() => const Welcome());
        }
      } else {
        // User is authenticated but has no Firestore document
        Get.offAll(() => const Welcome());
      }
    } on TimeoutException catch (e) {
      debugPrint("Firestore timeout: $e");
      Get.offAll(() => RootNavigationPage());
    } catch (e) {
      debugPrint("Routing Error: $e");
      // Check if it's a network error
      if (e.toString().contains('network') || e.toString().contains('connection')) {
        debugPrint("Network error detected, proceeding to home page for authenticated user");
        Get.offAll(() => RootNavigationPage());
      } else {
        // On other errors, safest bet is usually the Login screen
        Get.offAll(() => const SplashWithButtons());
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const OnbaordBg(),
        Scaffold(
          backgroundColor: Colors.transparent,
          body: Center(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo - Using the custom logo.png with Neon effect
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryNeon.withOpacity(0.3),
                          blurRadius: 40,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: Image.asset(
                      'assets/images/logoo.png',
                      width: 170,
                    ),
                  ),
                  Center(
                    child: const Text(
                      "Step Count",
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Move to the Rhythm",
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 30),
                  const CircularProgressIndicator(color: AppColors.primaryNeon,)
                ],
              ),
            ),
          ),
        )
      ],
    );
  }
}