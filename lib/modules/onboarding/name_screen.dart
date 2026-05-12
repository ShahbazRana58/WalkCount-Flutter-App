import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walkcount/modules/onboarding/welcome_user.dart';
import '../../widgets/onbaord_bg.dart';
import '../home/root_navigation.dart';

class WhoAreYou extends StatefulWidget {
  const WhoAreYou({super.key});

  @override
  State<WhoAreYou> createState() => _WhoAreYouState();
}

class _WhoAreYouState extends State<WhoAreYou>
  with SingleTickerProviderStateMixin{
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  late AnimationController _controller;
  late Animation<Offset> _floatAnimation;

  @override
  void initState() {
    super.initState();
    // Character floating animation
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _floatAnimation = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(0, 0.04), // Moves down by 4%
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutSine,
    ));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _handleNext() {
    if (_formKey.currentState!.validate()) {
      Get.to(
            () => const WelcomeUser(),
        arguments: _nameController.text,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const OnbaordBg(),
        Scaffold(
          extendBodyBehindAppBar: true,
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: SingleChildScrollView(
              child: Container(
                height: MediaQuery.of(context).size.height - MediaQuery.of(context).padding.top - MediaQuery.of(context).padding.bottom,
                padding: const EdgeInsets.symmetric(horizontal: 30.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      const Spacer(flex: 1),

                      // Name Input Section
                      Align(
                        alignment: Alignment.centerLeft,
                        child: SizedBox(
                          width: 200,
                          child: TextFormField(
                            controller: _nameController,
                            cursorColor: Colors.white,
                            cursorHeight: 24,
                            style: const TextStyle(color: Colors.white, fontSize: 24),
                            decoration: InputDecoration(
                              hintText: "Name",
                              hintStyle: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 24),
                              enabledBorder: const UnderlineInputBorder(
                                borderSide: BorderSide(color: Colors.white24),
                              ),
                              focusedBorder: const UnderlineInputBorder(
                                borderSide: BorderSide(color: Colors.blueAccent),
                              ),
                              errorStyle: const TextStyle(color: Colors.redAccent),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return "Please enter your name";
                              }
                              return null;
                            },
                          ),
                        ),
                      ),

                      const Spacer(flex: 1),

                      // 1. Animated Chat Bubble
                      _buildAnimatedChatBubble(),

                      // 2. Animated Character Image
                      Expanded(
                        flex: 6,
                        child: Center(
                          child: SlideTransition(
                            position: _floatAnimation,
                            child: Image.asset(
                              'assets/images/mini.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),

                      // Buttons
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 30),
                        child: Column(
                          children: [
                            Container(
                              width: double.infinity,
                              height: 55,
                              decoration: BoxDecoration(
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.white.withOpacity(0.2),
                                    blurRadius: 25,
                                    spreadRadius: 1,
                                  )
                                ],
                              ),
                              child: ElevatedButton(
                                onPressed: _handleNext,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: Colors.black,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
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
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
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
            ),
          ),
        )
      ],
    );
  }
  Widget _buildAnimatedChatBubble() {
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ClipPath(
            clipper: ChatBubbleClipper(),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: CustomPaint(
                painter: ChatBubblePainter(),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 20, 40, 35),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Animated Title
                      TypewriterText(
                        text: "HI, I’M MINI",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Animated Subtitle (with a slight delay)
                      TypewriterText(
                        text: "Your friend and guide",
                        speed: const Duration(milliseconds: 40),
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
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