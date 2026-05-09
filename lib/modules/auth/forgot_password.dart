import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/button.dart';
import '../../widgets/snackbar.dart';
import '../../widgets/text_field.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController _emailController = TextEditingController();
  bool _busy = false;

  Future<void> _handleResetPassword() async {
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      TopSnackBar.show(message: "enter_email".tr, isSuccess: false);
      return;
    }

    // Basic email validation regex
    if (!GetUtils.isEmail(email)) {
      TopSnackBar.show(message: "enter_valid_email".tr, isSuccess: false);
      return;
    }

    setState(() => _busy = true);

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

      TopSnackBar.show(
        message: "reset_link_sent".tr,
        isSuccess: true,
      );

      // Return to login after a short delay
      Future.delayed(const Duration(seconds: 2), () {
        Get.back();
      });

    } on FirebaseAuthException catch (e) {
      String errorMsg = "error_occurred".tr;
      if (e.code == 'user-not-found') {
        errorMsg = "user_not_found".tr;
      } else if (e.code == 'invalid-email') {
        errorMsg = "email_badly_formatted".tr;
      }
      TopSnackBar.show(message: errorMsg, isSuccess: false);
    } catch (e) {
      TopSnackBar.show(message: "failed_send_reset".tr, isSuccess: false);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
            onPressed: () => Get.back(),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(
              children: [
                const SizedBox(height: 20),
                const Text("WalkCount",
                    style: TextStyle(color: AppColors.primaryNeon, fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 40),
                Text("restore".tr,
                    style: TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.bold)),
                Text("access".tr,
                    style: TextStyle(color: Color(0xFF7C83FD), fontSize: 38, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),
                Text(
                    "enter_email_recovery".tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 1.2)
                ),
                const SizedBox(height: 50),
                VibeTextField(
                    label: "email_label".tr,
                    hint: "email_hint".tr,
                    icon: Icons.email_outlined,
                    controller: _emailController
                ),
                const SizedBox(height: 40),
                VibeButton(
                  text: _busy ? "sending_link".tr : "send_reset_link".tr,
                  onPressed: _busy ? () {} : _handleResetPassword,
                ),
                const SizedBox(height: 30),
                TextButton(
                  onPressed: () => Get.back(),
                  child: Text(
                      "back_to_login".tr,
                      style: TextStyle(color: Colors.white70, fontSize: 12, letterSpacing: 1.0)
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}