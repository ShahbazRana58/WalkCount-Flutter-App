import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../widgets/button.dart';
import '../../widgets/snackbar.dart';
import '../../widgets/text_field.dart';
import 'login.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  // Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // Firebase instances
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  bool _busy = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignUp() async {
    if (_busy) return;

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    // 1. Basic Validation
    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      TopSnackBar.show(message: "required_fields".tr, isSuccess: false);
      return;
    }

    // --- NEW EMAIL VALIDATION START ---
    // Checks if the email ends with @gmail.com
    if (!email.toLowerCase().endsWith('@gmail.com')) {
      TopSnackBar.show(
          message: "only_gmail_allowed".tr,
          isSuccess: false
      );
      return;
    }

    if (password.length < 6) {
      TopSnackBar.show(message: "weak_password".tr, isSuccess: false);
      return;
    }

    setState(() => _busy = true);

    try {
      // 2. Create User in Firebase Auth
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // 4. Create Firestore Document
      await _createNewUserDoc(userCredential.user, name, email);

      // 5. Sign out immediately so they can't access the app until verified
      await _auth.signOut();

      TopSnackBar.show(message: "signup_success".tr, isSuccess: true);

      // Navigate to Login
      Get.offAll(() => const LoginScreen());

    } on FirebaseAuthException catch (e) {
      String errorMsg;

      // Handle Translated Firebase Errors
      switch (e.code) {
        case 'email-already-in-use':
          errorMsg = "email_already_in_use".tr;
          break;
        case 'invalid-email':
          errorMsg = "invalid_email_address".tr;
          break;
        case 'weak-password':
          errorMsg = "weak_password".tr;
          break;
        case 'too-many-requests':
          errorMsg = "error_too_many_requests".tr;
          break;
        default:
          errorMsg = e.message ?? "error_unexpected".tr;
      }
      TopSnackBar.show(message: errorMsg, isSuccess: false);
    } catch (e) {
      TopSnackBar.show(message: "error_unexpected".tr, isSuccess: false);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createNewUserDoc(User? user, String name, String email) async {
    if (user == null) return;
    String currentLanguage = Get.locale?.toString() ?? 'en_US';
    await _db.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'name': name,
      'email': email,
      'role': 'user',
      'photoUrl': '',
      'language': currentLanguage,
      'authProvider': 'email',
      'createdAt': FieldValue.serverTimestamp(),
      'lastLogin': FieldValue.serverTimestamp(),
    });

    await user.updateDisplayName(name);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
          backgroundColor: AppColors.background,
          body: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 65),
                    const Text("WalkCount",
                        style: TextStyle(color: AppColors.primaryNeon, fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Text("begin_your".tr, style: TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.bold)),
                    Text("journey".tr, style: TextStyle(color: Color(0xFF7C83FD), fontSize: 38, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Text("create_digital_aura".tr, style: TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 1.2)),
                    const SizedBox(height: 30),

                    VibeTextField(label: "full_name".tr, hint: "name_hint".tr, icon: Icons.person_outline, controller: _nameController),
                    const SizedBox(height: 20),
                    VibeTextField(label: "email_label".tr, hint: "email_hint".tr, icon: Icons.email_outlined, controller: _emailController),
                    const SizedBox(height: 20),
                    VibeTextField(label: "password_label".tr, hint: "password_hint".tr, icon: Icons.lock_outline, isPassword: true, controller: _passwordController),

                    const SizedBox(height: 30),
                    VibeButton(
                        text: _busy ? "creating_aura".tr : "create_aura".tr,
                        onPressed: _busy ? (){} : () {
                      _handleSignUp();
                    }),
                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text("already_have_aura".tr, style: TextStyle(color: Colors.white70)),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Text("vibe_in_signup".tr,
                              style: TextStyle(color: Colors.pinkAccent, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              height: 1.5,
                              letterSpacing: 0.5
                          ),
                          children: [
                            TextSpan(text: "signup_agreement".tr, style: TextStyle(fontSize: 13)),
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: GestureDetector(
                                onTap: () {
                                  // TODO: Navigate to Privacy Policy
                                  print("Privacy Policy tapped");
                                },
                                child: Text(
                                  "privacy".tr,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.primaryNeon,
                                    fontWeight: FontWeight.bold,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ),
                            TextSpan(text: "and".tr, style: TextStyle(fontSize: 13)),
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: GestureDetector(
                                onTap: () {
                                  // TODO: Navigate to Terms
                                  print("Terms tapped");
                                },
                                child: Text(
                                  "terms".tr,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.primaryNeon,
                                    fontWeight: FontWeight.bold,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
              Positioned(
                top: MediaQuery.of(context).padding.top + 10,
                left: 20,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
                    onPressed: () => Get.back(),
                  ),
                ),
              ),
            ],
          )
      ),
    );
  }
}