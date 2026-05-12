import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:walkcount/widgets/onbaord_bg.dart';

import 'login.dart';
import 'signup.dart';

class SplashWithButtons extends StatelessWidget {
  const SplashWithButtons({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // 1. Background Gradients
          const OnbaordBg(),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spacer(flex: 2),

                  // 3. Central Rhombus (Diamond) Logo
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 10, bottom: 0),
                      child: Image.asset(
                          'assets/images/logoo.png',
                        width: 200,
                      ),
                    )
                  ),
                  const SizedBox(height: 15),
                  Center(
                    child: const Text(
                      'Step Count',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                        height: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                  Center(
                    child: const Text(
                      'Stay in your Rhythm',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        height: 1.1,
                      ),
                    ),
                  ),


                  const Spacer(flex: 2),

                  // 4. Main Typography
                  const Text(
                    'MOVE A LITTLE.\nFEEL BETTER.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'No pressure. No strict fitness goals.\nJust gentle movement throughout your day.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 48),

                  // 5. Buttons Row
                  Row(
                    children: [
                      // Sign In Button with Glow
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                color: Colors.white.withOpacity(0.2),
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: () {
                              Get.to(() => const LoginScreen());
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black,
                              minimumSize: const Size.fromHeight(56),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28),
                              ),
                            ),
                            child: const Text('Sign in', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Sign Up Button (Outlined)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Get.to(() => const SignUpScreen());
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(56),
                            side: const BorderSide(color: Colors.white24),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                          child: const Text('Sign up'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}