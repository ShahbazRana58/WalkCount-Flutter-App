import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:walkcount/widgets/snackbar.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/gradient_wrapper.dart';
import '../../widgets/onbaord_bg.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
  bool _obscureOldPassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool _validatePasswords() {
    if (_oldPasswordController.text.trim().isEmpty) {
      TopSnackBar.show(message: "error_enter_current_password".tr, isSuccess: false);
      return false;
    }

    if (_newPasswordController.text.trim().length < 6) {
      TopSnackBar.show(message: "error_password_length".tr, isSuccess: false);
      return false;
    }

    if (_newPasswordController.text != _confirmPasswordController.text) {
      TopSnackBar.show(message: "error_passwords_mismatch".tr, isSuccess: false);
      return false;
    }

    return true;
  }

  Future<void> _updatePassword() async {
    if (!_validatePasswords()) return;

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      final email = user?.email;

      if (email == null) {
        throw Exception('No user email found');
      }

      final credential = EmailAuthProvider.credential(
        email: email,
        password: _oldPasswordController.text.trim(),
      );

      await user!.reauthenticateWithCredential(credential);
      await user.updatePassword(_newPasswordController.text.trim());

      Get.back();
      TopSnackBar.show(message: "snack_password_updated".tr, isSuccess: true);
    } catch (e) {
      String errorMessage = "error_update_failed".tr;

      if (e.toString().contains('wrong-password') || e.toString().contains('invalid-credential')) {
        errorMessage = "error_incorrect_current_password".tr;
      } else if (e.toString().contains('too-many-requests')) {
        errorMessage = "error_too_many_attempts".tr;
      } else if (e.toString().contains('weak-password')) {
        errorMessage = "error_weak_password".tr;
      }

      TopSnackBar.show(message: errorMessage, isSuccess: false);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const OnbaordBg(path: 'assets/images/analytics-bg.png',),
        Scaffold(
          extendBodyBehindAppBar: true,
          backgroundColor: Colors.transparent,
          body: Stack(
            children: [
              SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(
                      left: 24,
                      right: 24,
                      top: MediaQuery.of(context).padding.top + 10,
                      bottom: 30
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 60),
                      _buildHeader(),
                      const SizedBox(height: 40),
                      _buildPasswordCard(),
                      const SizedBox(height: 30),
                      _buildUpdateButton(),
                    ],
                  ),
                ),
              ),
              _buildBackButton(context),
            ],
          ),
        )
      ],
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "change_password_header_title".tr,
          style: const TextStyle(
            color: AppColors.textMain,
            fontSize: 32,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "change_password_header_subtitle".tr,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: AppColors.textSecondary.withOpacity(0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.lock_outline_rounded,
                  color: Colors.orange,
                  size: 30,
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "change_password_card_header".tr.toUpperCase(),
                      style: TextStyle(
                        color: AppColors.textSecondary.withOpacity(0.6),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "change_password_card_subtitle".tr,
                      style: const TextStyle(
                        color: AppColors.textMain,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),
          _buildOldPasswordField(),
          const SizedBox(height: 16),
          _buildNewPasswordField(),
          const SizedBox(height: 16),
          _buildConfirmPasswordField(),
        ],
      ),
    );
  }

  Widget _buildOldPasswordField() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.textSecondary.withOpacity(0.1),
        ),
      ),
      child: TextField(
        controller: _oldPasswordController,
        obscureText: _obscureOldPassword,
        style: const TextStyle(
          color: AppColors.textMain,
          fontSize: 16,
        ),
        decoration: InputDecoration(
          labelText: "label_current_password".tr,
          labelStyle: TextStyle(
            color: AppColors.textSecondary.withOpacity(0.5),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
          prefixIcon: Icon(
            Icons.lock_outline_rounded,
            color: AppColors.textSecondary.withOpacity(0.4),
            size: 20,
          ),
          suffixIcon: IconButton(
            onPressed: () => setState(() => _obscureOldPassword = !_obscureOldPassword),
            icon: Icon(
              _obscureOldPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              color: AppColors.textSecondary.withOpacity(0.3),
              size: 20,
            ),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }

  Widget _buildNewPasswordField() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.textSecondary.withOpacity(0.1),
        ),
      ),
      child: TextField(
        controller: _newPasswordController,
        obscureText: _obscureNewPassword,
        style: const TextStyle(
          color: AppColors.textMain,
          fontSize: 16,
        ),
        decoration: InputDecoration(
          labelText: "label_new_password".tr,
          labelStyle: TextStyle(
            color: AppColors.textSecondary.withOpacity(0.5),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
          prefixIcon: Icon(
            Icons.lock_reset_outlined,
            color: AppColors.textSecondary.withOpacity(0.4),
            size: 20,
          ),
          suffixIcon: IconButton(
            onPressed: () => setState(() => _obscureNewPassword = !_obscureNewPassword),
            icon: Icon(
              _obscureNewPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              color: AppColors.textSecondary.withOpacity(0.3),
              size: 20,
            ),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }

  Widget _buildConfirmPasswordField() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.textSecondary.withOpacity(0.1),
        ),
      ),
      child: TextField(
        controller: _confirmPasswordController,
        obscureText: _obscureConfirmPassword,
        style: const TextStyle(
          color: AppColors.textMain,
          fontSize: 16,
        ),
        decoration: InputDecoration(
          labelText: "label_confirm_password".tr,
          labelStyle: TextStyle(
            color: AppColors.textSecondary.withOpacity(0.5),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
          prefixIcon: Icon(
            Icons.check_circle_outline,
            color: AppColors.textSecondary.withOpacity(0.4),
            size: 20,
          ),
          suffixIcon: IconButton(
            onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
            icon: Icon(
              _obscureConfirmPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              color: AppColors.textSecondary.withOpacity(0.3),
              size: 20,
            ),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }

  Widget _buildUpdateButton() {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withOpacity(0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _updatePassword,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          elevation: 0,
        ),
        child: _isLoading
            ? const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF2D4A43)),
          ),
        )
            : Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "btn_update_password".tr,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.lock_reset_rounded, size: 20),
          ],
        ),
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