import 'package:flutter/material.dart';

class AppColors {
  static const Color background = Color(0xFF0D0B14);
  static const Color surface = Color(0xFF1A1625);
  static const Color primaryNeon = Color(0xFFBB86FC);
  static const Color secondaryNeon = Color(0xFF7000FF);
  static const Color textMain = Colors.white;
  static const Color textSecondary = Color(0xFF9E9E9E);
  static const Color accentPink = Color(0xFFE91E63);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFFC084FC), Color(0xFF6366F1)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient borderGradient = LinearGradient(
    colors: [Color(0xFF9333EA), Color(0xFF3B82F6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // static const backgroundGradient = LinearGradient(
  //   begin: Alignment.topCenter,
  //   end: Alignment.bottomCenter,
  //   colors: [
  //     Color(0xFF1A1A1A), // Dark charcoal
  //     Color(0xFF121212), // Near black
  //   ],
  // );
  static const backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF1E2529), // Near black with a hint of navy
      Color(0xFF121212), // Deep matte black
    ],
  );
}