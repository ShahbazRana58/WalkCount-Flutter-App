import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_colors.dart';
import '../../core/services/foreground_service_manager.dart';
import '../../widgets/onbaord_bg.dart';
import '../auth/login.dart';
import '../history/history_screen.dart';
import 'change_password.dart';
import 'manage_profile.dart';
import 'privacy_terms_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final user = FirebaseAuth.instance.currentUser;
  bool _isChangingLanguage = false;

  bool get isEmailProvider {
    return user?.providerData.any((p) => p.providerId == 'password') ?? false;
  }

  String _getCurrentLanguageName() {
    final currentLocale = Get.locale?.languageCode ?? 'en';
    switch (currentLocale) {
      case 'en':
        return 'English';
      case 'de':
        return 'Deutsch';
      case 'fr':
        return 'Français';
      default:
        return 'English';
    }
  }

  Future<String> _getCurrentLanguageCode() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return 'en';

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      return doc.data()?['language'] ?? 'en';
    } catch (e) {
      return 'en';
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
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Padding(
                padding: const EdgeInsets.only(left: 10),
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
            ),
          ),
          body: SafeArea(
            top: false,
            child: StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).snapshots(),
                builder: (context, snapshot) {
                  String currentGoal = "6,000";
                  if (snapshot.hasData && snapshot.data!.exists) {
                    currentGoal = (snapshot.data!.data() as Map<String, dynamic>)['daily_goal']?.toString() ?? "6,000";
                  }

                  return SingleChildScrollView(
                    padding: EdgeInsets.only(
                        left: 24, right: 24,
                        top: MediaQuery.of(context).padding.top,
                        bottom: 30
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(),
                        const SizedBox(height: 30),

                        _buildSectionTitle("settings_section_personal".tr.toUpperCase()),
                        _buildSettingsGroup([
                          _buildMenuRow(Icons.person_outline, "menu_manage_profile".tr, null,
                              onTap: () => Get.to(() => const ManageProfileScreen())),
                          if (isEmailProvider)
                            _buildMenuRow(Icons.lock_outline, "menu_change_password".tr, null,
                                onTap: () => Get.to(() => const ChangePasswordScreen())),
                        ]),

                        const SizedBox(height: 30),
                        _buildSectionTitle("settings_section_preferences".tr.toUpperCase()),
                        _buildSettingsGroup([
                          _buildMenuRow(Icons.history, "History".tr, null,
                              onTap: () => Get.to(() => const HistoryScreen(isFromSettings: true,))),
                          _buildMenuRow(Icons.ads_click_rounded, "menu_daily_goal".tr, currentGoal,
                              onTap: () => _showGoalDialog(context, double.parse(currentGoal.replaceAll(',', '')))),
                          _buildMenuRow(Icons.language, "menu_language".tr, _getCurrentLanguageName(),
                              onTap: () => _showLanguageDialog(context)),
                        ]),

                        const SizedBox(height: 30),
                        _buildSectionTitle("settings_section_account".tr.toUpperCase()),
                        _buildSettingsGroup([
                          _buildMenuRow(Icons.privacy_tip_outlined, "Privacy & Terms", null,
                              onTap: () => Get.to(() => const PrivacyTermsPage())),
                          _buildMenuRow(Icons.logout_rounded, "menu_logout".tr, null,
                              onTap: () => _showLogoutDialog(context)),
                        ]),
                      ],
                    ),
                  );
                }
            ),
          ),
        )
      ],
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      barrierColor: Colors.black54, // Dim the background
      pageBuilder: (context, anim1, anim2) => const SizedBox(),
      transitionBuilder: (context, anim1, anim2, child) {
        return Transform.scale(
          scale: anim1.value,
          child: Opacity(
            opacity: anim1.value,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15), // Glass blur
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A1A24).withOpacity(0.7), // Semi-transparent dark
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.1), // Subtle "glass" edge
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent, // Required for text/icons inside Dialog
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Logout Icon Container (Updated to purple/glow style)
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFF6E6B8F).withOpacity(0.2),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF6E6B8F).withOpacity(0.2),
                                    blurRadius: 15,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.logout_rounded,
                                size: 32,
                                color: Color(0xFF7C83FD), // Reference color from login screen
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              "logout_dialog_title".tr,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              "logout_dialog_message".tr,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.7),
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 32),
                            Row(
                              children: [
                                // Cancel Button (Transparent)
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => Get.back(),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size(double.infinity, 50),
                                      side: BorderSide(color: Colors.white.withOpacity(0.1)),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(25),
                                      ),
                                    ),
                                    child: Text("btn_cancel".tr),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // Logout Button (Glow/Solid)
                                Expanded(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF7C83FD).withOpacity(0.3),
                                          blurRadius: 15,
                                          spreadRadius: 1,
                                        ),
                                      ],
                                    ),
                                    child: ElevatedButton(
                                      onPressed: () async {
                                        Get.back();
                                        await _performLogout();
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor: Colors.black,
                                        minimumSize: const Size(double.infinity, 50),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(25),
                                        ),
                                      ),
                                      child: Text(
                                        "menu_logout".tr,
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _performLogout() async {
    try {
      await ForegroundServiceManager.stop();
      await FirebaseAuth.instance.signOut();
      Get.offAll(() => const LoginScreen());
    } catch (e) {
      debugPrint("Error during logout: $e");
      await FirebaseAuth.instance.signOut();
      Get.offAll(() => const LoginScreen());
    }
  }

  void _showGoalDialog(BuildContext context, double currentGoal) {
    double selectedGoal = currentGoal;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          backgroundColor: AppColors.surface.withOpacity(0.9),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("goal_dialog_title".tr, style: const TextStyle(color: AppColors.textMain, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 30),
                Text("${selectedGoal.toInt()}", style: const TextStyle(color: AppColors.textMain, fontSize: 42, fontWeight: FontWeight.bold)),
                Slider(
                  value: selectedGoal,
                  min: 500, max: 6000, divisions: 22,
                  activeColor: AppColors.accentPink,
                  onChanged: (val) => setDialogState(() => selectedGoal = val),
                ),
                const SizedBox(height: 30),
                ElevatedButton(
                  onPressed: () async {
                    await FirebaseFirestore.instance.collection('users').doc(user?.uid).set({
                      'daily_goal': selectedGoal.toInt(),
                    }, SetOptions(merge: true));
                    
                    // Update cache so StepTrackerProvider gets the new goal immediately
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setInt('cached_daily_goal', selectedGoal.toInt());
                    
                    Get.back();
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFB4E6D8), foregroundColor: const Color(0xFF2D4A43), minimumSize: const Size(double.infinity, 50)),
                  child: Text("btn_update_goal".tr),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showLanguageDialog(BuildContext context) async {
    final currentLanguageCode = await _getCurrentLanguageCode();
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("select_language".tr, style: const TextStyle(color: AppColors.textMain, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),
                
                // Language options
                _buildLanguageOption(
                  context: context,
                  setDialogState: setDialogState,
                  languageCode: 'en',
                  languageName: 'English',
                  flag: '🇬🇧',
                  isSelected: currentLanguageCode == 'en',
                ),
                
                const SizedBox(height: 12),
                
                _buildLanguageOption(
                  context: context,
                  setDialogState: setDialogState,
                  languageCode: 'de',
                  languageName: 'Deutsch',
                  flag: '🇩🇪',
                  isSelected: currentLanguageCode == 'de',
                ),
                
                const SizedBox(height: 12),
                
                _buildLanguageOption(
                  context: context,
                  setDialogState: setDialogState,
                  languageCode: 'fr',
                  languageName: 'Français',
                  flag: '🇫🇷',
                  isSelected: currentLanguageCode == 'fr',
                ),
                
                const SizedBox(height: 24),
                
                // Cancel button
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Get.back(),
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: AppColors.textSecondary,
                      side: BorderSide(color: AppColors.textSecondary.withOpacity(0.3)),
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text("cancel".tr),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageOption({
    required BuildContext context,
    required StateSetter setDialogState,
    required String languageCode,
    required String languageName,
    required String flag,
    required bool isSelected,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isChangingLanguage ? null : () async {
          if (isSelected) return; // Already selected
          
          setDialogState(() => _isChangingLanguage = true);
          
          try {
            // Update Firestore
            await FirebaseFirestore.instance.collection('users').doc(user?.uid).set({
              'language': languageCode,
            }, SetOptions(merge: true));
            
            // Update app locale
            await Get.updateLocale(Locale(languageCode));
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('language_code', languageCode);
            
            // Close dialog
            if (context.mounted) {
              Get.back();
            }
            
            // Refresh settings page to show updated language
            if (mounted) {
              setState(() {});
            }
            
          } catch (e) {
            debugPrint("Error changing language: $e");
            // Show error message
            if (context.mounted) {
              Get.snackbar(
                "error".tr,
                "language_change_error".tr,
                backgroundColor: Colors.red.withOpacity(0.8),
                colorText: Colors.white,
              );
            }
          } finally {
            setDialogState(() => _isChangingLanguage = false);
          }
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected 
                ? const Color(0xFF2D4A43).withOpacity(0.2)
                : Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected 
                  ? const Color(0xFFB4E6D8).withOpacity(0.5)
                  : Colors.white.withOpacity(0.1),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              // Flag emoji
              Text(
                flag,
                style: const TextStyle(fontSize: 24),
              ),
              const SizedBox(width: 16),
              
              // Language name
              Expanded(
                child: Text(
                  languageName,
                  style: TextStyle(
                    color: isSelected ? AppColors.textMain : AppColors.textSecondary,
                    fontSize: 16,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
              
              // Selection indicator or loading
              if (_isChangingLanguage && isSelected)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFB4E6D8)),
                  ),
                )
              else if (isSelected)
                Icon(
                  Icons.check_circle,
                  color: const Color(0xFFB4E6D8),
                  size: 20,
                )
              else
                const SizedBox(width: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "settings_title".tr,
          style: const TextStyle(
            color: AppColors.textMain,
            fontSize: 32,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          "settings_subtitle".tr,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        title,
        style: TextStyle(
          color: AppColors.textSecondary.withOpacity(0.5),
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  Widget _buildSettingsGroup(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: AppColors.textSecondary.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildMenuRow(IconData icon, String title, String? trailing, {VoidCallback? onTap}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap ?? () {},
        borderRadius: BorderRadius.circular(28),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Row(
            children: [
              Icon(icon, color: AppColors.textMain.withOpacity(0.7), size: 22),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textMain,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (trailing != null)
                Text(
                  trailing,
                  style: TextStyle(
                    color: AppColors.textSecondary.withOpacity(0.6),
                    fontSize: 14,
                  ),
                ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppColors.textSecondary.withOpacity(0.3),
                size: 14,
              ),
            ],
          ),
        ),
      ),
    );
  }
}