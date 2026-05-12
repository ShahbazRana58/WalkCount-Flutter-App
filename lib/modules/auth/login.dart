import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkcount/modules/auth/signup.dart';
import 'package:walkcount/modules/home/root_navigation.dart';
import 'package:walkcount/widgets/onbaord_bg.dart';
import '../../../core/services/google_auth_service.dart';
import '../../core/services/foreground_service_manager.dart';
import '../../widgets/snackbar.dart';
import '../onboarding/welcome.dart';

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
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            // Ambient background gradients
            const OnbaordBg(),

            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 40),

                    // Logo Section
                    Row(
                      children: [
                        Image.asset(
                          'assets/images/logoo.png',
                          width: 100,
                        ),
                      ],
                    ),

                    const SizedBox(height: 40),

                    // Header
                    const Text(
                      "Welcome Back",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Let's get back into rhythm.",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 16,
                      ),
                    ),

                    const SizedBox(height: 48),

                    // Input Fields
                    _buildFieldLabel("Email Identifier"),
                    _buildSSTextField(
                      controller: _emailController,
                      hint: "Email",
                    ),

                    const SizedBox(height: 24),

                    _buildFieldLabel("Secret Key"),
                    _buildSSTextField(
                      controller: _passwordController,
                      hint: "............",
                      isPassword: true,
                    ),

                    const SizedBox(height: 48),

                    // 1. Primary Login Button (White with Glow)
                    Container(
                      decoration: BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withOpacity(0.2),
                            blurRadius: 25,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: _busy ? null : _handleEmailLogin,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          minimumSize: const Size.fromHeight(56),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          _busy ? "Signing in..." : "Sign In", // Updated label for login context
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // 2. Google Button
                    OutlinedButton(
                      onPressed: _googlebusy? null : _handleGoogle,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(56),
                        side: BorderSide(color: Colors.white.withOpacity(0.2)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.g_mobiledata, size: 30), // Using built-in icon as placeholder
                          const SizedBox(width: 8),
                          const Text("Continue with Google"),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),
                    Divider(color: Colors.white.withOpacity(0.1)),
                    const SizedBox(height: 32),

                    // Footer
                    Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Don't have an account? ",
                            style: TextStyle(color: Colors.white.withOpacity(0.5)),
                          ),
                          GestureDetector(
                            onTap: () => Get.to(() => SignUpScreen()),
                            child: const Text(
                              "Sign up",
                              style: TextStyle(
                                color: Color(0xFF7C83FD),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            if (_googlebusy || _busy)
              const Positioned.fill(
                child: Center(child: CircularProgressIndicator(color: Colors.white)),
              ),
          ],
        ),
      ),
    );
  }

  // --- Helper Widgets matching SS style ---

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 4),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
      ),
    );
  }

  Widget _buildSSTextField({
    required TextEditingController controller,
    required String hint,
    bool isPassword = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.white.withOpacity(0.2)),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF7C83FD), width: 1),
        ),
      ),
    );
  }
}