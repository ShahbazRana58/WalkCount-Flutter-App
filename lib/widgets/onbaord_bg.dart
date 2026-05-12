import 'package:flutter/material.dart';

class OnbaordBg extends StatelessWidget {
  final String? path;
  const OnbaordBg({super.key, this.path});

  @override
  Widget build(BuildContext context) {
    // Corrected logic: If path is null OR empty, use the default asset.
    // Otherwise, use the dynamic path provided.
    final String imagePath = (path == null || path!.isEmpty)
        ? 'assets/images/onboard_bg.png'
        : path!;

    return SizedBox.expand( // Cleaner way to occupy full screen than Container
      child: Image.asset(
        imagePath,
        fit: BoxFit.cover,
        // Optional: Add an errorBuilder in case the dynamic path is invalid
        errorBuilder: (context, error, stackTrace) {
          return Image.asset('assets/images/onboard_bg.png', fit: BoxFit.cover);
        },
      ),
    );
  }
}