import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:walkcount/modules/home/tuturial/tuturial3.dart';
import 'package:walkcount/widgets/onbaord_bg.dart';

class Tuturial2 extends StatefulWidget {
  const Tuturial2({super.key});

  @override
  State<Tuturial2> createState() => _Tuturial2State();
}

class _Tuturial2State extends State<Tuturial2>
    with SingleTickerProviderStateMixin{
  late AnimationController _controller;
  late Animation<Offset> _animation;

  @override
  void initState() {
    super.initState();

    // 1. Initialize the controller
    _controller = AnimationController(
      duration: const Duration(seconds: 1), // Speed of one movement cycle
      vsync: this,
    )..repeat(reverse: true); // This makes it go back and forth infinitely

    // 2. Define the vertical offset (0.05 is a subtle 5% movement)
    _animation = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(0, 0.05),
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutSine, // Smooth start and stop
    ));
  }

  @override
  void dispose() {
    _controller.dispose(); // Always dispose controllers to prevent memory leaks
    super.dispose();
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
            child: Column(
              children: [
                const SizedBox(height: 40),
                // 1. Rhythm Scale (Consistent with Screen 1)
                _buildRhythmScale(),
            
                const SizedBox(height: 30),
            
                // 2. Speech Bubble / Tooltip
                _buildSpeechBubble("Your body has a rhythm..."),
            
                const SizedBox(height: 30),
            
                // 3. Central Character
                Center(
                  child: SlideTransition(
                    position: _animation,
                    child: Image.asset(
                      'assets/images/mini.png',
                      height: 280,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
            
                const Spacer(),
            
                // 4. Bottom Title
                const Text(
                  "YOUR RHYTHM",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2.0,
                  ),
                ),
                const SizedBox(height: 40),
                _buildNextButton(),
                const SizedBox(height: 60),
              ],
            ),
          ),
        )
      ],
    );
  }

  Widget _buildNextButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 45),
      child: ElevatedButton(
        onPressed: () => Get.to(
              () => const Tuturial3(),
          transition: Transition.noTransition, // Removes the sliding animation
          duration: Duration.zero,             // Ensures an instant swap
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          elevation: 10,
          shadowColor: Colors.white.withOpacity(0.5),
        ),
        child: const Text("Next", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildRhythmScale() {
    const Color brandTeal = Color(0xFF15FFAB);
    const Color brandBlue = Color(0xFF3B42FF);
    const Color brandRed = Color(0xFFE94235);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildLabelWithLine("Low activity", isLeft: true),
              _buildLabelWithLine("High", isLeft: false),
            ],
          ),
          const SizedBox(height: 8),
          Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Row(
                children: [
                  _buildSegment(24, brandBlue),
                  const SizedBox(width: 4),
                  Expanded(flex: 2, child: _buildSegment(double.infinity, brandTeal)),
                  const SizedBox(width: 4),
                  Expanded(flex: 2, child: _buildSegment(double.infinity, brandTeal, isGradient: true)),
                  const SizedBox(width: 4),
                  _buildSegment(24, brandRed),
                ],
              ),
              // Glowing Thumb
              Positioned(
                left: 140,
                child: Container(
                  height: 32,
                  width: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(color: Colors.white.withOpacity(0.8), blurRadius: 12),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildBalanceBracket(),
        ],
      ),
    );
  }

  Widget _buildLabelWithLine(String text, {required bool isLeft}) {
    return Column(
      crossAxisAlignment: isLeft ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      children: [
        Text(text, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w300)),
        const SizedBox(height: 4),
        Container(height: 6, width: 1, color: Colors.white38),
      ],
    );
  }

  Widget _buildBalanceBracket() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: CustomPaint(
            size: const Size(double.infinity, 10),
            painter: BracketPainter(),
          ),
        ),
        const Text(
          "Balance",
          style: TextStyle(color: Colors.white60, fontSize: 12, fontStyle: FontStyle.italic),
        )
      ],
    );
  }

  Widget _buildSpeechBubble(String text) {
    return Column(
      children: [
        // Little Arrow pointing up
        CustomPaint(
          size: const Size(15, 8),
          painter: TrianglePainter(),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF2A2A2A).withOpacity(0.8),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white10),
          ),
          child: TypewriterText( // <--- Changed this
            text: text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w400,
            ),
            speed: const Duration(milliseconds: 70), // Adjust typing speed here
          ),
        ),
      ],
    );
  }

  Widget _buildSegment(double width, Color color, {bool isGradient = false}) {
    return Container(
      height: 12,
      width: width == double.infinity ? null : width,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        color: isGradient ? null : color,
        gradient: isGradient
            ? LinearGradient(
          colors: [const Color(0xFF15FFAB), const Color(0xFF15FFAB).withOpacity(0.2)],
        )
            : null,
      ),
    );
  }
}

// Painter for the 'Balance' bracket line
class BracketPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white38
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(0, 8);
    path.lineTo(size.width * 0.38, 8);
    path.moveTo(size.width * 0.62, 8);
    path.lineTo(size.width, 8);
    path.lineTo(size.width, 0);

    canvas.drawPath(path, paint);
  }
  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

// Painter for the tooltip triangle
class TrianglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2A2A2A).withOpacity(0.8)
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(size.width / 2, 0);
    path.lineTo(0, size.height);
    path.lineTo(size.width, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }
  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

class TypewriterText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final Duration speed;

  const TypewriterText({
    super.key,
    required this.text,
    this.style,
    this.speed = const Duration(milliseconds: 50),
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String>(
      stream: _typewriterStream(text, speed),
      builder: (context, snapshot) {
        return Text(
          snapshot.data ?? "",
          style: style,
        );
      },
    );
  }

  Stream<String> _typewriterStream(String text, Duration speed) async* {
    for (int i = 1; i <= text.length; i++) {
      await Future.delayed(speed);
      yield text.substring(0, i);
    }
  }
}