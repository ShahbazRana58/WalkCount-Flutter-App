import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class GradientWrapper extends StatelessWidget {
  final Widget child;
  
  const GradientWrapper({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: AppColors.backgroundGradient,
      ),
      child: child,
    );
  }
}
