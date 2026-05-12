import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../widgets/onbaord_bg.dart';
import '../../widgets/snackbar.dart';
import '../home/root_navigation.dart';

class CreateProfile extends StatefulWidget {
  const CreateProfile({super.key});

  @override
  State<CreateProfile> createState() => _CreateProfileState();
}

class _CreateProfileState extends State<CreateProfile> {
  bool _showTooltip = true;
  bool _isLoading = false;
  String? _selectedGender = 'Male';
  String? _selectedLanguage;
  
  // Unit selection
  String _selectedHeightUnit = 'CM';
  String _selectedWeightUnit = 'KG';

  // Stats Controllers
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _ageController = TextEditingController();

  final List<String> _languages = ["English", "German", "French"];

  Future<void> _handleNext() async {
    // Get name from arguments (passed from previous screens)
    final String userName = Get.arguments ?? "User";
    
    // Validate required fields
    final height = _heightController.text.trim();
    final weight = _weightController.text.trim();
    final age = _ageController.text.trim();
    
    if (height.isEmpty || weight.isEmpty || age.isEmpty) {
      TopSnackBar.show(message: "Please fill in all fields: height, weight, and age", isSuccess: false);
      return;
    }
    
    if (_selectedLanguage == null) {
      TopSnackBar.show(message: "Please select a language", isSuccess: false);
      return;
    }
    
    setState(() => _isLoading = true);
    
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Map language selection to language code
        String languageCode = 'en';
        switch (_selectedLanguage) {
          case 'German':
            languageCode = 'de';
            break;
          case 'French':
            languageCode = 'fr';
            break;
          default:
            languageCode = 'en';
        }
        
        // Update user profile in Firestore
        await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
          'name': userName,
          'language': languageCode,
          'height': double.tryParse(height) ?? 0,
          'weight': double.tryParse(weight) ?? 0,
          'age': int.tryParse(age) ?? 0,
          'gender': _selectedGender?.toLowerCase() ?? 'male',
          'setupComplete': true,
        });

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('language_code', languageCode);
        await prefs.setBool('setupComplete', true);
        
        TopSnackBar.show(message: "Profile created successfully!", isSuccess: true);
        
        // Navigate to root navigation screen
        Get.offAll(() => RootNavigationPage());
      }
    } catch (e) {
      TopSnackBar.show(message: "Failed to save profile. Please try again.", isSuccess: false);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get name from arguments (passed from previous screens)
    final String userName = Get.arguments ?? "User";

    return Stack(
      children: [
        const OnbaordBg(),
        GestureDetector(
          onTap: () {
            if (_showTooltip) setState(() => _showTooltip = false);
            FocusScope.of(context).unfocus();
          },
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 25.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    const Text(
                      "Create Your Profile",
                      style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                    ),
                    const Text(
                      "Create Your Initial Profile To Get Started",
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                    const SizedBox(height: 30),

                    // Gender Selection
                    const Text("What is your Gender?", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                    const Text("Please select your gender for better personalized\nhealth experience.",
                        style: TextStyle(color: Colors.white54, fontSize: 12)),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        _buildGenderOption("Male", "assets/images/malee.png"),
                        const SizedBox(width: 20),
                        _buildGenderOption("Female", "assets/images/femalee.png"),
                      ],
                    ),

                    const SizedBox(height: 30),
                    const Text("Select Your language", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 12),

                    // Glassmorphic Dropdown
                    _buildGlassContainer(
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedLanguage,
                          hint: const Text("Select Language", style: TextStyle(color: Colors.white38)),
                          dropdownColor: const Color(0xFF1A1A1A).withOpacity(0.9), // Dark glass menu
                          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white54),
                          isExpanded: true,
                          style: const TextStyle(color: Colors.white),
                          items: _languages.map((String lang) {
                            return DropdownMenuItem(
                              value: lang,
                              child: Text(lang),
                            );
                          }).toList(),
                          onChanged: (val) => setState(() => _selectedLanguage = val),
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),
                    const Text("Physical Stats", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                    const Text("Tap the unit to change (KG,LB,CM,FT)", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w400)),
                    const SizedBox(height: 15),

                    // Stats Row
                    Row(
                      children: [
                        _buildHeightField(),
                        const SizedBox(width: 15),
                        _buildWeightField(),
                        const SizedBox(width: 15),
                        _buildStatField("Age", _ageController),
                      ],
                    ),

                    const SizedBox(height: 60),

                    // Buttons
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 30.0),
                      child: _buildPrimaryButton(_isLoading ? "Saving..." : "Next", _isLoading ? (){} : () => _handleNext()),
                    ),
                    const SizedBox(height: 15),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 30.0),
                      child: _buildSecondaryButton("Skip Tutorial", _isLoading ? (){} : () async{
                        final user = FirebaseAuth.instance.currentUser;
                        if(user != null){
                          await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
                            'setupComplete': true,
                          });
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.setBool('setupComplete', true);
                          Get.offAll(RootNavigationPage());
                        } else {
                          Get.offAll(RootNavigationPage());
                        }
                      }),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ),

        // PIXEL PERFECT TOOLTIP LAYER
        if (_showTooltip)
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.3), // Slightly darker for focus
              child: Stack(
                children: [
                  Positioned(
                    bottom: 220,
                    right: 30,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // Glass Chat Bubble
                        ClipPath(
                          clipper: TooltipBubbleClipper(),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                            child: Container(
                              width: 320,
                              padding: const EdgeInsets.fromLTRB(15, 15, 15, 25),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.12),
                                border: Border.all(color: Colors.white24),
                              ),
                              // Wrapping in Material fixes the underline and allows Buttons to work
                              child: Material(
                                color: Colors.transparent,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        userName,
                                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      "Before starting your activity I want to know more about you",
                                      style: TextStyle(color: Colors.white70, fontSize: 12),
                                    ),
                                    const SizedBox(height: 12),
                                    // OK BUTTON
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: InkWell(
                                        onTap: () => setState(() => _showTooltip = false),
                                        borderRadius: BorderRadius.circular(20),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: Colors.blueAccent.withOpacity(0.8),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: const Text(
                                            "OK",
                                            style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Character Image
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: Image.asset('assets/images/mini.png', width: 80),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // --- Helper Widgets ---

  Widget _buildGenderOption(String label, String asset) {
    bool isSelected = _selectedGender == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedGender = label),
      child: _buildGlassContainer(
        width: 110,
        height: 100,
        borderColor: isSelected ? Colors.blueAccent : Colors.white10,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(asset, height: 50),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(color: isSelected ? Colors.white : Colors.white54, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeightField() {
    return Expanded(
      child: _buildGlassContainer(
        height: 80,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Height label with unit selector
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text("Height", style: const TextStyle(color: Colors.white, fontSize: 11)),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedHeightUnit = _selectedHeightUnit == 'CM' ? 'FT' : 'CM';
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white.withOpacity(0.2)),
                    ),
                    child: Text(
                      _selectedHeightUnit,
                      style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
            TextField(
              controller: _heightController,
              textAlign: TextAlign.center,
              cursorColor: Colors.white,
              cursorHeight: 20,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white, fontSize: 18),
              decoration: const InputDecoration(border: InputBorder.none, isDense: true),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeightField() {
    return Expanded(
      child: _buildGlassContainer(
        height: 80,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Weight label with unit selector
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text("Weight", style: const TextStyle(color: Colors.white, fontSize: 11)),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedWeightUnit = _selectedWeightUnit == 'KG' ? 'LB' : 'KG';
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white.withOpacity(0.2)),
                    ),
                    child: Text(
                      _selectedWeightUnit,
                      style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
            TextField(
              controller: _weightController,
              textAlign: TextAlign.center,
              cursorColor: Colors.white,
              cursorHeight: 20,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white, fontSize: 18),
              decoration: const InputDecoration(border: InputBorder.none, isDense: true),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatField(String hint, TextEditingController controller) {
    return Expanded(
      child: _buildGlassContainer(
        height: 80,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(hint, style: const TextStyle(color: Colors.white, fontSize: 11)),
            TextField(
              controller: controller,
              textAlign: TextAlign.center,
              cursorColor: Colors.white,
              cursorHeight: 20,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white, fontSize: 18),
              decoration: const InputDecoration(border: InputBorder.none, isDense: true),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassContainer({Widget? child, double? width, double? height, Color? borderColor}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: width,
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: borderColor ?? Colors.white10),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildPrimaryButton(String text, VoidCallback onPressed) {
    return Container(
      width: double.infinity,
      height: 55,
      decoration: BoxDecoration(
        boxShadow: [BoxShadow(color: Colors.white.withOpacity(0.2), blurRadius: 20)],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        ),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildSecondaryButton(String text, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: Colors.white.withOpacity(0.2)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        ),
        child: Text(text, style: const TextStyle(color: Colors.white)),
      ),
    );
  }
}

// Custom Clipper for the Tooltip Bubble (Tail on the bottom right)
class TooltipBubbleClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    double r = 15;
    double tW = 15;
    double tH = 10;
    return Path()
      ..moveTo(r, 0)
      ..lineTo(size.width - r, 0)
      ..arcToPoint(Offset(size.width, r), radius: Radius.circular(r))
      ..lineTo(size.width, size.height - r - tH)
      ..arcToPoint(Offset(size.width - r, size.height - tH), radius: Radius.circular(r))
    // Tail
      ..lineTo(size.width - 30, size.height - tH)
      ..quadraticBezierTo(size.width - 40, size.height - tH, size.width - 45, size.height)
      ..quadraticBezierTo(size.width - 50, size.height - tH, size.width - 60, size.height - tH)
      ..lineTo(r, size.height - tH)
      ..arcToPoint(Offset(0, size.height - r - tH), radius: Radius.circular(r))
      ..lineTo(0, r)
      ..arcToPoint(Offset(r, 0), radius: Radius.circular(r))
      ..close();
  }
  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}