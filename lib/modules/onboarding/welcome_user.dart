import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../widgets/onbaord_bg.dart';
import '../home/root_navigation.dart';
import 'create_profile.dart';

class WelcomeUser extends StatefulWidget {
  const WelcomeUser({super.key});

  @override
  State<WelcomeUser> createState() => _WelcomeUserState();
}

class _WelcomeUserState extends State<WelcomeUser>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _floatAnimation;

  @override
  void initState() {
    super.initState();
    // 1. CHARACTER FLOATING ANIMATION SETUP
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true); // Back and forth infinitely

    _floatAnimation = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(0, 0.04), // Subtle 4% downward movement
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutSine, // Smooth natural movement
    ));
  }

  @override
  void dispose() {
    _controller.dispose(); // Always dispose controllers
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Retrieve the name passed from the previous screen
    final String userName = Get.arguments ?? "User";

    return Stack(
      children: [
        const OnbaordBg(),
        Scaffold(
          extendBodyBehindAppBar: true,
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30.0),
              child: Column(
                children: [
                  const Spacer(flex: 3),

                  // Chat Bubble
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ClipPath(
                      clipper: ChatBubbleClipper(),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: CustomPaint(
                          painter: ChatBubblePainter(),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(25, 25, 25, 35),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // 2. ANIMATED TEXT (Title)
                                TypewriterText(
                                  text: "Welcome $userName",
                                  speed: const Duration(milliseconds: 60), // Adjust speed
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                // 2. ANIMATED TEXT (Subtitle - with delay)
                                TypewriterText(
                                  text: "Let's get to know each other .",
                                  speed: const Duration(milliseconds: 50),
                                  // This slight difference in speed and start makes it look more natural
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.8),
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Character Image
                  Expanded(
                    flex: 6,
                    child: Center(
                      // 3. APPLY FLOATING ANIMATION
                      child: SlideTransition(
                        position: _floatAnimation,
                        child: Image.asset(
                          'assets/images/mini.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),

                  // Action Buttons
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 30.0),
                    child: Column(
                      children: [
                        Container(
                          width: double.infinity,
                          height: 55,
                          decoration: BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                color: Colors.white.withOpacity(0.3),
                                blurRadius: 30,
                                spreadRadius: 2,
                              )
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: () => Get.to(() => const CreateProfile(), arguments: userName),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                            ),
                            child: const Text(
                              "Next",
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                          ),
                        ),
                        const SizedBox(height: 15),
                        SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: OutlinedButton(
                            onPressed: () async {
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
                            },
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: Colors.white.withOpacity(0.2)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                            ),
                            child: const Text(
                              "Skip Tutorial",
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(flex: 1),
                ],
              ),
            ),
          ),
        )
      ],
    );
  }
}

class ChatBubblePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final path = _getBubblePath(size);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Clips the background for the glassmorphism effect
class ChatBubbleClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _getBubblePath(size);

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Shared path logic for the rounded box and bottom-centered tail
Path _getBubblePath(Size size) {
  double radius = 20;
  double tailWidth = 20;
  double tailHeight = 12;

  return Path()
    ..moveTo(radius, 0)
    ..lineTo(size.width - radius, 0)
    ..arcToPoint(Offset(size.width, radius), radius: Radius.circular(radius))
    ..lineTo(size.width, size.height - radius - tailHeight)
    ..arcToPoint(Offset(size.width - radius, size.height - tailHeight), radius: Radius.circular(radius))
    ..lineTo(size.width / 2 + tailWidth / 2, size.height - tailHeight)
  // The Tail
    ..quadraticBezierTo(size.width / 2, size.height - tailHeight, size.width / 2, size.height)
    ..quadraticBezierTo(size.width / 2, size.height - tailHeight, size.width / 2 - tailWidth / 2, size.height - tailHeight)
    ..lineTo(radius, size.height - tailHeight)
    ..arcToPoint(Offset(0, size.height - radius - tailHeight), radius: Radius.circular(radius))
    ..lineTo(0, radius)
    ..arcToPoint(Offset(radius, 0), radius: Radius.circular(radius))
    ..close();
}

class TypewriterText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final Duration speed;

  const TypewriterText({
    super.key,
    required this.text,
    this.style,
    this.speed = const Duration(milliseconds: 70),
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String>(
      stream: Stream.periodic(speed, (count) => text.substring(0, count + 1))
          .take(text.length),
      builder: (context, snapshot) {
        return Text(
          snapshot.data ?? "",
          style: style,
        );
      },
    );
  }
}