import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:walkcount/widgets/snackbar.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/gradient_wrapper.dart';
import '../../widgets/onbaord_bg.dart';

class ManageProfileScreen extends StatefulWidget {
  const ManageProfileScreen({super.key});

  @override
  State<ManageProfileScreen> createState() => _ManageProfileScreenState();
}

class _ManageProfileScreenState extends State<ManageProfileScreen> {
  final user = FirebaseAuth.instance.currentUser;
  final TextEditingController _nameController = TextEditingController();
  bool _isLoading = false;
  final String maleProfileUrl = "assets/images/malee.png";
  final String femaleProfileUrl = "assets/images/femalee.png";

  String? _selectedImageUrl;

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
                child: FutureBuilder<DocumentSnapshot>(
                  future: FirebaseFirestore.instance.collection('users').doc(user?.uid).get(),
                  builder: (context, snapshot) {
                    if (snapshot.hasData && _nameController.text.isEmpty) {
                      final data = snapshot.data!.data() as Map<String, dynamic>?;

                      if (data != null) {
                        _nameController.text = data['name'] ?? "";

                        if (data.containsKey('profileUrl')) {
                          _selectedImageUrl ??= data['profileUrl'];
                        }
                      }
                    }

                    return SingleChildScrollView(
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
                          _buildImageSelection(),
                          const SizedBox(height: 20),
                          _buildProfileCard(),
                          const SizedBox(height: 30),
                          _buildSaveButton(),
                        ],
                      ),
                    );
                  },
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
          "profile_header_title".tr,
          style: const TextStyle(
            color: AppColors.textMain,
            fontSize: 32,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "profile_header_subtitle".tr,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildImageSelection() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _imageOption(maleProfileUrl, "profile_label_male".tr),
        const SizedBox(width: 40),
        _imageOption(femaleProfileUrl, "profile_label_female".tr),
      ],
    );
  }

  Widget _imageOption(String url, String label) {
    bool isSelected = _selectedImageUrl == url;
    return GestureDetector(
      onTap: () => setState(() => _selectedImageUrl = url),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? AppColors.accentPink : Colors.transparent,
                width: 3,
              ),
            ),
            child: CircleAvatar(
              radius: 40,
              backgroundColor: AppColors.surface,
              backgroundImage: AssetImage(url),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? AppColors.accentPink : AppColors.textSecondary,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          )
        ],
      ),
    );
  }

  Widget _buildProfileCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: AppColors.textSecondary.withOpacity(0.1),
          width: 1,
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
                  color: AppColors.accentPink.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  color: AppColors.accentPink,
                  size: 30,
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "profile_card_header".tr.toUpperCase(),
                      style: TextStyle(
                        color: AppColors.textSecondary.withOpacity(0.6),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "profile_card_subtitle".tr,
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
          _buildEmailField(),
          const SizedBox(height: 20),
          _buildNameField(),
        ],
      ),
    );
  }

  Widget _buildEmailField() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.textSecondary.withOpacity(0.1),
        ),
      ),
      child: TextField(
        controller: TextEditingController(text: user?.email),
        enabled: false,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 16,
        ),
        decoration: InputDecoration(
          labelText: "profile_label_email".tr,
          labelStyle: TextStyle(
            color: AppColors.textSecondary.withOpacity(0.5),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
          prefixIcon: Icon(
            Icons.mail_outline_rounded,
            color: AppColors.textSecondary.withOpacity(0.4),
            size: 20,
          ),
          suffixIcon: Container(
            padding: const EdgeInsets.all(8),
            child: Icon(
              Icons.lock_outline,
              color: AppColors.textSecondary.withOpacity(0.3),
              size: 16,
            ),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }

  Widget _buildNameField() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.textSecondary.withOpacity(0.1),
        ),
      ),
      child: TextField(
        controller: _nameController,
        style: const TextStyle(
          color: AppColors.textMain,
          fontSize: 16,
        ),
        decoration: InputDecoration(
          labelText: "profile_label_name".tr,
          labelStyle: TextStyle(
            color: AppColors.textSecondary.withOpacity(0.5),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
          prefixIcon: Icon(
            Icons.person_outline_rounded,
            color: AppColors.textSecondary.withOpacity(0.4),
            size: 20,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.accentPink.withOpacity(0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _saveProfile,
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
              "btn_save_changes".tr,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.check_rounded, size: 20),
          ],
        ),
      ),
    );
  }

  Future<void> _saveProfile() async {
    if (_selectedImageUrl == null) {
      TopSnackBar.show(message: "snack_select_image".tr, isSuccess: false);
      return;
    }

    if (_nameController.text.isEmpty) {
      TopSnackBar.show(message: "snack_enter_name".tr, isSuccess: false);
      return;
    }

    setState(() => _isLoading = true);

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user?.uid)
          .update({
        'name': _nameController.text.trim(),
        'profileUrl': _selectedImageUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Get.back();
      TopSnackBar.show(message: "snack_profile_updated".tr, isSuccess: true);
    } catch (e) {
      TopSnackBar.show(message: e.toString(), isSuccess: false);
    } finally {
      setState(() => _isLoading = false);
    }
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