import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkcount/modules/auth/signup.dart';
import 'package:walkcount/modules/home/root_navigation.dart';
import '../../../core/services/google_auth_service.dart';
import '../../core/services/foreground_service_manager.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/button.dart';
import '../../widgets/snackbar.dart';
import '../../widgets/text_field.dart';
import '../onboarding/welcome.dart';
import 'forgot_password.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GoogleAuthService _googleAuth = GoogleAuthService();

  bool _busy = false;
  bool _googlebusy = false;
  bool _googleInitialized = false;
  Future<void> updateLastLoginTime() async {
    final User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'last_login': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true)); // Use merge: true to avoid overwriting other data
        print("Last login time updated for user: ${user.uid}");
      } catch (e) {
        print("Failed to update last login: $e");
      }
    }
  }
  Future<void> _handleGoogle() async {
    if (_googlebusy) return;
    setState(() => _googlebusy = true);

    try {
      if (!_googleInitialized) {
        await _googleAuth.ensureInitialized(
          clientId: Platform.isIOS
              ? '402681754403-s14asc1godt3h3eai77d47b63o99lli7.apps.googleusercontent.com'
              : '402681754403-8hmqdm1bd51fb26dnu49t6519ioc00aa.apps.googleusercontent.com',
          serverClientId:
          '402681754403-a6gi41r3laiht907r4e18jl43bghn7ng.apps.googleusercontent.com',
        );
        _googleInitialized = true;
      }

      final cred = await _googleAuth.signInWithGoogle();
      if (cred == null) {
        await FirebaseAuth.instance.signOut();
        return;
      } else {
        await ForegroundServiceManager.start();
        await _syncUserLanguage();

        // 1. Fetch the document created/updated by the service
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(cred.user!.uid)
            .get();

        // 2. Check the flag
        bool isSetupComplete = false;
        if (userDoc.exists) {
          isSetupComplete = userDoc.data()?['setupComplete'] ?? false;
        }
        await updateLastLoginTime();

        // 3. Navigate accordingly
        if (isSetupComplete) {
          Get.offAll(() => RootNavigationPage());
          TopSnackBar.show(message: "google_success".tr);
        } else {
          Get.offAll(() => const Welcome());
        }
      }


    } catch (e) {
      TopSnackBar.show(message: "google_failed".tr, isSuccess: false);
      print(e.toString());
      print(e.toString());
      print(e.toString());
    } finally {
      if (mounted) setState(() => _googlebusy = false);
    }
  }
  Future<void> _syncUserLanguage() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (doc.exists && doc.data() != null) {
        final String? langCode = doc.data()!['language'];
        if (langCode != null && langCode.isNotEmpty) {
          // Save to local storage
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('language_code', langCode);
          
          // Apply language change
          Locale targetLocale;
          switch (langCode) {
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
      }
    } catch (e) {
      debugPrint("Error syncing language: $e");
    }
  }
  Future<void> _handleEmailLogin() async {
    if (_busy) return;

    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      TopSnackBar.show(message: "required_fields".tr, isSuccess: false);
      return;
    }

    setState(() => _busy = true);

    await Future.delayed(const Duration(seconds: 1));

    try {
      // 1. Perform standard Firebase Auth Sign-in
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
          email: email,
          password: password
      );

      User? user = userCredential.user;

      if (user != null) {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          final userData = userDoc.data() as Map<String, dynamic>;
          bool isDeleted = userData['isDeleted'] ?? false;

          if (isDeleted) {
            await _auth.signOut();
            if (mounted) {
              setState(() => _busy = false);
              TopSnackBar.show(message: "user_deleted".tr, isSuccess: false);
            }
            return;
          }
        }
      }

      // 4. Success Flow
      if (mounted) {
        await ForegroundServiceManager.start();
        await _syncUserLanguage();

        // Check if setup is complete
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user?.uid)
            .get();

        bool isSetupComplete = false;
        if (userDoc.exists) {
          isSetupComplete = userDoc.data()?['setupComplete'] ?? false;
        }
        await updateLastLoginTime();
        if (isSetupComplete) {
          // Replace LanguageScreen() with your actual HomeScreen()
          Get.offAll(() => RootNavigationPage());
          TopSnackBar.show(message: "welcome_back".tr);
        } else {
          Get.offAll(() => const Welcome());
          TopSnackBar.show(message: "complete_profile".tr);
        }
      }

    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _busy = false);

      String errorMsg = "error_unexpected".tr;
      switch (e.code) {
        case 'invalid-credential':
          errorMsg = "error_invalid_credential".tr;
          break;
        case 'user-disabled':
          errorMsg = "error_user_disabled".tr;
          break;
        case 'too-many-requests':
          errorMsg = "error_too_many_requests".tr;
          break;
        default:
          errorMsg = e.message ?? "error_unexpected".tr;
      }
      TopSnackBar.show(message: errorMsg, isSuccess: false);

    } catch (e) {
      if (mounted) setState(() => _busy = false);
      TopSnackBar.show(message: "error_unexpected".tr, isSuccess: false);
    } finally {
      // Ensure busy is false if we didn't navigate away
      if (mounted) setState(() => _busy = false);
    }
  }

  // Inside _LoginScreenState
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          children: [
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 30),
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    const Text("WalkCount", style: TextStyle(color: AppColors.primaryNeon, fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 20),
                    Text("welcome".tr, style: TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.bold)),
                    Text("back".tr, style: TextStyle(color: Color(0xFF7C83FD), fontSize: 38, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Text("digital_aura_hint".tr, style: TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 1.2)),
                    const SizedBox(height: 40),
                    VibeTextField(label: "email_label".tr, hint: "email_hint".tr, icon: Icons.email_outlined, controller: _emailController),
                    const SizedBox(height: 20),
                    VibeTextField(label: "password_label".tr, hint: "password_hint".tr, icon: Icons.lock_outline, isPassword: true, controller: _passwordController),
                    // Inside your LoginScreen build method:
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          // Navigate to the new screen
                          Get.to(() => const ForgotPasswordScreen());
                        },
                        child: Text("forgot_password".tr,
                            style: TextStyle(color: Colors.blueAccent, fontSize: 12)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    VibeButton(
                        text: _busy ? "logging_in".tr : "login_button".tr,
                        onPressed: _busy ? (){} : () {
                      _handleEmailLogin();
                    }),
                    const SizedBox(height: 30),
                    Text("connect_socials".tr, style: TextStyle(color: AppColors.textSecondary, fontSize: 10)),
                    const SizedBox(height: 20),
                    _buildGoogleButton(),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text("no_account".tr, style: TextStyle(color: Colors.white70)),
                        TextButton(
                            onPressed: () {
                              Get.to(SignUpScreen());
                            },
                            child: Text(
                                "begin_journey".tr,
                                style: TextStyle(
                                    color: Colors.pinkAccent,
                                    fontWeight: FontWeight.bold
                                )
                            )
                        ),
                      ],
                    )
                  ],
                ),
              ),
            ),

            // Language Toggle
            Positioned(
              top: MediaQuery.of(context).padding.top + 10,
              right: 20,
              child: _buildModernLanguageDropdown(),
            ),
            // --- ADD THIS BLOCKER LAYER HERE ---
            if (_googlebusy)
              Container(
                color: Colors.black.withOpacity(0.3), // Semi-transparent overlay
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(
                        color: AppColors.primaryNeon,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        "loading".tr,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoogleButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton(
        // onPressed: _busy ? null : _handleGoogle,
        onPressed: (){
          _handleGoogle();
        },
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.primaryNeon),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.g_mobiledata, size: 45,),
            Text(
              "google_login".tr,
              style: TextStyle(
                  color: AppColors.textMain,
                  fontSize: 16,
                  fontWeight: FontWeight.bold
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModernLanguageDropdown() {
    // Current selected code fallback to 'en'
    final currentLanguageCode = Get.locale?.languageCode ?? 'en';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primaryNeon.withOpacity(0.4), width: 1),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: currentLanguageCode,
          icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.primaryNeon, size: 20),
          dropdownColor: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          onChanged: (String? newLangCode) {
            if (newLangCode != null) {
              Locale targetLocale;
              switch (newLangCode) {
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
              Get.updateLocale(targetLocale);
            }
          },
          items: const [
            DropdownMenuItem(
              value: 'en',
              child: Text("🇬🇧 EN", style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
            ),
            DropdownMenuItem(
              value: 'de',
              child: Text("🇩🇪 DE", style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
            ),
            DropdownMenuItem(
              value: 'fr',
              child: Text("🇫🇷 FR", style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}