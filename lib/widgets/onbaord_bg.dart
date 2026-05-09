import 'package:flutter/material.dart';

class OnbaordBg extends StatelessWidget {
  const OnbaordBg({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      child: Image.asset('assets/images/onboard_bg.png', fit: BoxFit.cover),
    );
  }
}
