
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';
import 'scanner_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {

  late final AnimationController _loaderController;

  @override
  void initState() {
    super.initState();

    _loaderController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    _startApp();
  }

  Future<void> _startApp() async {
    try {
      await Future.wait([
        Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        ),
        Future.delayed(const Duration(seconds: 3)),
      ]);
    } catch (e) {
      debugPrint('App initialization error: $e');
    }

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const ScannerScreen()),
    );
  }

  @override
  void dispose() {
    _loaderController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF001D50),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;

          return Stack(
            fit: StackFit.expand,
            children: [

              // ORIGINAL DESIGN - KEEP EVERYTHING STATIC
              Image.asset(
                'assets/images/jupitous_splash.png',
                fit: BoxFit.fill,
              ),

              // COVER THE STATIC PNG LOADER AND TEXT
              Positioned(
                top: height * 0.588,
                left: width * 0.30,
                width: width * 0.40,
                height: height * 0.105,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: 0.85,
                      colors: [
                        Color(0xFF00266C),
                        Color(0xFF00266C),
                        Color(0x0000266C),
                      ],
                      stops: [0.0, 0.72, 1.0],
                    ),
                  ),
                ),
              ),

              // REAL ANIMATED LOADER
              Positioned(
                top: height * 0.598,
                left: 0,
                right: 0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [

                    AnimatedBuilder(
                      animation: _loaderController,
                      builder: (context, child) {
                        return Transform.rotate(
                          angle: _loaderController.value * 6.283185307,
                          child: child,
                        );
                      },
                      child: SizedBox(
                        width: width * 0.12,
                        height: width * 0.12,
                        child: CustomPaint(
                          painter: JupitousLoaderPainter(),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // PULSING LOADING TEXT
                    AnimatedBuilder(
                      animation: _loaderController,
                      builder: (context, child) {
                        final opacity = 0.65 +
                            (0.35 *
                                (1 -
                                    (_loaderController.value - 0.5)
                                        .abs() *
                                        2));

                        return Opacity(
                          opacity: opacity,
                          child: child,
                        );
                      },
                      child: const Text(
                        'Loading...',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// JUPITOUS GREEN + WHITE ANIMATED LOADING RING
class JupitousLoaderPainter extends CustomPainter {

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(
      size.width / 2,
      size.height / 2,
    );

    final radius = size.width / 2 - 2.5;

    final rect = Rect.fromCircle(
      center: center,
      radius: radius,
    );

    // DARK BACKGROUND TRACK
    final trackPaint = Paint()
      ..color = Colors.white.withOpacity(0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5;

    canvas.drawCircle(center, radius, trackPaint);

    // GREEN AND WHITE ROTATING RING
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        colors: [
          Color(0xFF00C853),
          Color(0xFF20C997),
          Colors.white,
          Colors.white,
          Color(0xFF20C997),
          Color(0xFF00C853),
        ],
        stops: [
          0.0,
          0.35,
          0.48,
          0.72,
          0.88,
          1.0,
        ],
      ).createShader(rect);

    canvas.drawArc(
      rect,
      0,
      6.283185307,
      false,
      ringPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
