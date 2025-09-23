import 'package:flutter/material.dart';

import '../../data/theme_colors.dart';

class AnimatedSplashScreen extends StatefulWidget {
  const AnimatedSplashScreen({super.key});

  @override
  State<AnimatedSplashScreen> createState() => _AnimatedSplashScreenState();
}

class _AnimatedSplashScreenState extends State<AnimatedSplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _pawController;
  late AnimationController _fadeController;
  late AnimationController _scaleController;

  late Animation<double> _logoScale;
  late Animation<double> _logoRotation;
  late Animation<double> _pawAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();

    // Initialize animation controllers
    _logoController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _pawController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    // Setup animations
    _logoScale = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _logoController,
      curve: Curves.elasticOut,
    ));

    _logoRotation = Tween<double>(
      begin: -0.5,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _logoController,
      curve: Curves.easeOutBack,
    ));

    _pawAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _pawController,
      curve: Curves.easeInOut,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    ));

    _bounceAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.bounceOut,
    ));

    // Start animations sequence
    _startAnimations();
  }

  void _startAnimations() async {
    // Start fade in
    _fadeController.forward();

    // Wait a bit then start logo animation
    await Future.delayed(const Duration(milliseconds: 300));
    _logoController.forward();

    // Start paw prints animation
    await Future.delayed(const Duration(milliseconds: 500));
    _pawController.forward();

    // Start bounce animation
    await Future.delayed(const Duration(milliseconds: 800));
    _scaleController.forward();

    // Navigate to next screen after animations complete
    await Future.delayed(const Duration(milliseconds: 3000));
    // Navigator.pushReplacement(...); // Navigate to your main screen
  }

  @override
  void dispose() {
    _logoController.dispose();
    _pawController.dispose();
    _fadeController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              ThemeColors.lighterBlue,
              Colors.yellow.shade50,
              Colors.white,
            ],
          ),
        ),
        child: Stack(
          children: [
            // Floating paw prints background
            ...List.generate(6, (index) => _buildFloatingPaw(index)),

            // Main content
            Center(
              child: AnimatedBuilder(
                animation: Listenable.merge([
                  _logoController,
                  _fadeController,
                  _scaleController,
                ]),
                builder: (context, child) {
                  return FadeTransition(
                    opacity: _fadeAnimation,
                    child: Transform.scale(
                      scale: _bounceAnimation.value,
                      child: Transform.scale(
                        scale: _logoScale.value,
                        child: Transform.rotate(
                          angle: _logoRotation.value,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Main logo
                              Container(
                                width: 200,
                                height: 200,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 20,
                                      spreadRadius: 5,
                                    ),
                                  ],
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: _buildLogo(),
                                ),
                              ),

                              const SizedBox(height: 40),

                              // App name (optional)
                              Text(
                                'Refq',
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue.shade700,
                                  letterSpacing: 2,
                                ),
                              ),

                              const SizedBox(height: 10),

                              Text(
                                'Caring for your beloved pets',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey.shade600,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Loading indicator at bottom
            Positioned(
              bottom: 80,
              left: 0,
              right: 0,
              child: AnimatedBuilder(
                animation: _fadeController,
                builder: (context, child) {
                  return FadeTransition(
                    opacity: _fadeAnimation,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return CustomPaint(
      size: const Size(160, 160),
      painter: LogoPainter(),
    );
  }

  Widget _buildFloatingPaw(int index) {
    final delays = [0, 200, 400, 600, 800, 1000];
    final positions = [
      const Offset(50, 150),
      const Offset(320, 200),
      const Offset(80, 400),
      const Offset(300, 450),
      const Offset(40, 600),
      const Offset(320, 650),
    ];

    return AnimatedBuilder(
      animation: _pawController,
      builder: (context, child) {
        final delayedAnimation = Tween<double>(
          begin: 0.0,
          end: 1.0,
        ).animate(CurvedAnimation(
          parent: _pawController,
          curve: Interval(
            delays[index] / 2000.0,
            (delays[index] + 800) / 2000.0,
            curve: Curves.easeOut,
          ),
        ));

        return Positioned(
          left: positions[index].dx,
          top: positions[index].dy,
          child: Transform.scale(
            scale: delayedAnimation.value,
            child: Opacity(
              opacity: delayedAnimation.value * 0.3,
              child: _buildPawPrint(index % 2 == 0 ? 30.0 : 25.0),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPawPrint(double size) {
    return CustomPaint(
      size: Size(size, size),
      painter: PawPrintPainter(),
    );
  }
}

class LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Draw hands (cream/beige color)
    final handsPaint = Paint()
      ..color = const Color(0xFFF5E6D3)
      ..style = PaintingStyle.fill;

    // Left hand
    final leftHandPath = Path();
    leftHandPath.moveTo(size.width * 0.2, size.height * 0.8);
    leftHandPath.quadraticBezierTo(
      size.width * 0.1, size.height * 0.6,
      size.width * 0.3, size.height * 0.5,
    );
    leftHandPath.quadraticBezierTo(
      size.width * 0.4, size.height * 0.4,
      size.width * 0.45, size.height * 0.6,
    );
    leftHandPath.close();
    canvas.drawPath(leftHandPath, handsPaint);

    // Right hand
    final rightHandPath = Path();
    rightHandPath.moveTo(size.width * 0.8, size.height * 0.8);
    rightHandPath.quadraticBezierTo(
      size.width * 0.9, size.height * 0.6,
      size.width * 0.7, size.height * 0.5,
    );
    rightHandPath.quadraticBezierTo(
      size.width * 0.6, size.height * 0.4,
      size.width * 0.55, size.height * 0.6,
    );
    rightHandPath.close();
    canvas.drawPath(rightHandPath, handsPaint);

    // Draw rabbit (blue)
    final rabbitPaint = Paint()
      ..color = const Color(0xFF4A90E2)
      ..style = PaintingStyle.fill;

    // Rabbit body
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.6, size.height * 0.45),
        width: size.width * 0.25,
        height: size.height * 0.35,
      ),
      rabbitPaint,
    );

    // Rabbit ears
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.55, size.height * 0.25),
        width: size.width * 0.08,
        height: size.height * 0.2,
      ),
      rabbitPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.65, size.height * 0.22),
        width: size.width * 0.08,
        height: size.height * 0.25,
      ),
      rabbitPaint,
    );

    // Draw bird (darker blue)
    final birdPaint = Paint()
      ..color = const Color(0xFF2E5C8A)
      ..style = PaintingStyle.fill;

    // Bird body
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.35, size.height * 0.35),
        width: size.width * 0.15,
        height: size.height * 0.12,
      ),
      birdPaint,
    );

    // Cat silhouette (golden yellow)
    final catPaint = Paint()
      ..color = const Color(0xFFFDB813)
      ..style = PaintingStyle.fill;

    // Cat body (simplified)
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.4, size.height * 0.55),
        width: size.width * 0.2,
        height: size.height * 0.25,
      ),
      catPaint,
    );

    // Cat ears
    final catEarPath = Path();
    catEarPath.moveTo(size.width * 0.32, size.height * 0.45);
    catEarPath.lineTo(size.width * 0.36, size.height * 0.38);
    catEarPath.lineTo(size.width * 0.4, size.height * 0.45);
    catEarPath.close();
    canvas.drawPath(catEarPath, catPaint);

    catEarPath.reset();
    catEarPath.moveTo(size.width * 0.4, size.height * 0.45);
    catEarPath.lineTo(size.width * 0.44, size.height * 0.38);
    catEarPath.lineTo(size.width * 0.48, size.height * 0.45);
    catEarPath.close();
    canvas.drawPath(catEarPath, catPaint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

class PawPrintPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.blue.shade300
      ..style = PaintingStyle.fill;

    // Main paw pad
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.7),
        width: size.width * 0.4,
        height: size.height * 0.3,
      ),
      paint,
    );

    // Toe pads
    final toePositions = [
      Offset(size.width * 0.3, size.height * 0.4),
      Offset(size.width * 0.5, size.height * 0.3),
      Offset(size.width * 0.7, size.height * 0.4),
      Offset(size.width * 0.8, size.height * 0.55),
    ];

    for (final pos in toePositions) {
      canvas.drawCircle(pos, size.width * 0.08, paint);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}