import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:walkcount/widgets/onbaord_bg.dart';
import '../../widgets/snackbar.dart';
import '../settings/privacy_terms_page.dart';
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
        backgroundColor: Colors.transparent, // Deep dark base
        body: Stack(
          children: [
            const OnbaordBg(),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 40),

                    // 2. Logo and App Name
                    Row(
                      children: [
                        Image.asset(
                          'assets/images/logoo.png',
                          width: 100,
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // 3. Header Text
                    const Text(
                      "Create Your Rhythm",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      "Start building healthier daily movement\nhabits with Mini.",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 16,
                        height: 1.4,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // 4. Input Fields
                    _buildFieldLabel("Full Name"),
                    _buildSSTextField(
                      controller: _nameController,
                      hint: "Name",
                    ),

                    const SizedBox(height: 20),

                    _buildFieldLabel("Email Identifier"),
                    _buildSSTextField(
                      controller: _emailController,
                      hint: "Email",
                    ),

                    const SizedBox(height: 20),

                    _buildFieldLabel("Secret Key"),
                    _buildSSTextField(
                      controller: _passwordController,
                      hint: "............",
                      isPassword: true,
                    ),

                    const SizedBox(height: 30),

                    // 5. Action Buttons
                    // Primary Glow Button
                    Container(
                      decoration: BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withOpacity(0.15),
                            blurRadius: 25,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: _busy ? null : _handleSignUp,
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
                          _busy ? "creating_aura".tr : "Create Account",
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // 6. Footer Links
                    Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Already have an account? ",
                            style: TextStyle(color: Colors.white.withOpacity(0.5)),
                          ),
                          GestureDetector(
                            onTap: () => Get.to(() => const LoginScreen()),
                            child: const Text(
                              "Sign In",
                              style: TextStyle(
                                color: Color(0xFF7C83FD),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 60),

                    // 7. Legal Text
                    GestureDetector(
                      onTap: () => Get.to(() => const PrivacyTermsPage()),
                      child: Center(
                        child: Column(
                          children: [
                            Text(
                              "By signing up you agree with our",
                              style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 13),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "Privacy ",
                                  style: TextStyle(color: const Color(0xFF7C83FD).withOpacity(0.8), fontWeight: FontWeight.w600),
                                ),
                                Text("and ", style: TextStyle(color: Colors.white.withOpacity(0.4))),
                                Text(
                                  "Term",
                                  style: TextStyle(color: const Color(0xFF7C83FD).withOpacity(0.8), fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Helper Widgets for the Image Style ---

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