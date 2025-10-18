import 'package:flutter/material.dart';
import 'package:refq_app/views/pages/welcome_page.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  late AnimationController _fadeController;
  late AnimationController _scaleController;
  late AnimationController _pawController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _float1;
  late Animation<double> _float2;
  late Animation<double> _float3;
  late Animation<double> _float4;

  final List<OnboardingData> _pages = [
    OnboardingData(
      title: "Rescue Map",
      subtitle: "Be a Street Guardian",
      description:
      "Spot an injured pet? Pin their location instantly and alert our community of compassionate rescuers. Every second counts—your action could save a life.",
      icon: Icons.location_on_rounded,
      primaryColor: const Color(0xFF064273), // Navy Blue
      secondaryColor: const Color(0xFF0A5A8A), // Medium Blue
      accentColor: const Color(0xFFFFE9C2), // Peach/Yellow
      backgroundColor: const Color(0xFF1A2332), // Dark Navy
    ),
    OnboardingData(
      title: "Adoption Hub",
      subtitle: "Where Love Finds Home",
      description:
      "Connect souls searching for companionship. List pets awaiting their forever families or discover your perfect match. Transform lives—one adoption at a time.",
      icon: Icons.favorite_rounded,
      primaryColor: const Color(0xFFFFE9C2), // Peach/Yellow
      secondaryColor: const Color(0xFFFFD699), // Golden
      accentColor: const Color(0xFF064273), // Navy Blue
      backgroundColor: const Color(0xFFFFE9C2), // Light Peach
    ),
    OnboardingData(
      title: "Pet Boarding",
      subtitle: "Care Beyond Boundaries",
      description:
      "Travel worry-free knowing your beloved companion is in trusted hands. Browse verified pet sitters, read real reviews, and book the perfect home away from home.",
      icon: Icons.home_rounded,
      primaryColor: const Color(0xFF064273), // Navy Blue
      secondaryColor: const Color(0xFF0A5A8A), // Medium Blue
      accentColor: const Color(0xFFFFE9C2), // Peach/Yellow (for arrows and icons)
      backgroundColor: const Color(0xFFB3E5FC), // Light Blue background
    ),
  ];

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _pawController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut),
    );

    _float1 = Tween<double>(begin: 0, end: 20).animate(
      CurvedAnimation(parent: _pawController, curve: Curves.easeInOut),
    );
    _float2 = Tween<double>(begin: -15, end: 15).animate(
      CurvedAnimation(parent: _pawController, curve: Curves.easeInOutSine),
    );
    _float3 = Tween<double>(begin: -10, end: 25).animate(
      CurvedAnimation(parent: _pawController, curve: Curves.easeInOutCubic),
    );
    _float4 = Tween<double>(begin: -20, end: 10).animate(
      CurvedAnimation(parent: _pawController, curve: Curves.easeInOutQuad),
    );

    _fadeController.forward();
    _scaleController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _fadeController.dispose();
    _scaleController.dispose();
    _pawController.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
    });
    _fadeController.reset();
    _scaleController.reset();
    _fadeController.forward();
    _scaleController.forward();
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const WelcomePage()),
      );
    }
  }

  void _skip() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const WelcomePage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentPageData = _pages[_currentPage];

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              currentPageData.backgroundColor,
              currentPageData.primaryColor,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Stack(
          children: [
            // Floating paws background with animation
            buildFloatingPaw(
                top: 50, left: 20, animation: _float1, size: 40, opacity: 0.35),
            buildFloatingPaw(
                top: 120, left: 300, animation: _float2, size: 50, opacity: 0.3),
            buildFloatingPaw(
                top: 500, left: 40, animation: _float3, size: 35, opacity: 0.25),
            buildFloatingPaw(
                top: 600, left: 250, animation: _float4, size: 45, opacity: 0.2),

            PageView.builder(
              controller: _pageController,
              onPageChanged: _onPageChanged,
              itemCount: _pages.length,
              itemBuilder: (context, index) {
                return _buildPage(_pages[index]);
              },
            ),
            Positioned(
              top: 50,
              right: 20,
              child: TextButton(
                onPressed: _skip,
                child: Text(
                  "Skip",
                  style: TextStyle(
                    color: currentPageData.accentColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 80, // Changed from 40 to 80 to move buttons higher
              left: 0,
              right: 0,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _pages.length,
                          (index) => _buildDot(index),
                    ),
                  ),
                  const SizedBox(height: 30),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _nextPage,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Ink(
                          decoration: BoxDecoration(
                            color: currentPageData.accentColor,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: currentPageData.accentColor.withOpacity(0.4),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Container(
                            alignment: Alignment.center,
                            child: Text(
                              _currentPage == _pages.length - 1
                                  ? "Get Started"
                                  : "Continue",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                                color: currentPageData.primaryColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildFloatingPaw({
    required double top,
    required double left,
    required Animation<double> animation,
    required double size,
    required double opacity,
  }) {
    return AnimatedBuilder(
      animation: _pawController,
      builder: (context, child) {
        return Positioned(
          top: top + animation.value,
          left: left,
          child: Icon(
            Icons.pets,
            size: size,
            color: _pages[_currentPage].accentColor.withOpacity(opacity),
          ),
        );
      },
    );
  }

  Widget _buildPage(OnboardingData data) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const Spacer(flex: 2),

            // Collaborative Logo + Feature Icon
            FadeTransition(
              opacity: _fadeAnimation,
              child: SizedBox(
                height: 200,
                width: double.infinity,
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    // Main Logo (positioned left, moving right)
                    TweenAnimationBuilder(
                      tween: Tween<double>(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 1200),
                      curve: Curves.easeOut,
                      builder: (context, double value, child) {
                        return Positioned(
                          left: -20 + (30 * value),
                          child: Image.asset(
                            "assets/images/logo2.png",
                            height: 120,
                          ),
                        );
                      },
                    ),

                    // Arrows - Vertical layout (one on top of the other)
                    Positioned(
                      left: 0,
                      right: 0,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Top Arrow (left to right - moving right)
                          TweenAnimationBuilder(
                            tween: Tween<double>(begin: 0, end: 1),
                            duration: const Duration(milliseconds: 1000),
                            builder: (context, double value, child) {
                              return Transform.translate(
                                offset: Offset(15 * value, 0),
                                child: Opacity(
                                  opacity: value,
                                  child: Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 28,
                                    color: data.accentColor,
                                  ),
                                ),
                              );
                            },
                          ),

                          const SizedBox(height: 0),

                          // Bottom Arrow (right to left - moving left)
                          TweenAnimationBuilder(
                            tween: Tween<double>(begin: 0, end: 1),
                            duration: const Duration(milliseconds: 1000),
                            builder: (context, double value, child) {
                              return Transform.translate(
                                offset: Offset(-15 * value, 0),
                                child: Opacity(
                                  opacity: value,
                                  child: Icon(
                                    Icons.arrow_back_rounded,
                                    size: 28,
                                    color: data.accentColor,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    // Feature Icon - positioned to the right (moving left)
                    TweenAnimationBuilder(
                      tween: Tween<double>(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 1200),
                      curve: Curves.easeOut,
                      builder: (context, double value, child) {
                        return Positioned(
                          right: 10 + (30 * value),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Main icon
                              Icon(
                                data.icon,
                                size: 60,
                                color: data.accentColor,
                              ),

                              // Paw overlay only for Rescue Map
                              if (data.title == "Rescue Map")
                                Positioned(
                                  bottom: -3,
                                  right: -3,
                                  child: Icon(
                                    Icons.pets,
                                    size: 22,
                                    color: data.accentColor,
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 50),

            FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                children: [
                  Text(
                    data.title,
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      fontStyle: FontStyle.italic,
                      color: data.accentColor,
                      letterSpacing: 1.2,
                      height: 1.2,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: data.accentColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: data.accentColor.withOpacity(0.5),
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      data.subtitle,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: data.accentColor,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Text(
                      data.description,
                      style: TextStyle(
                        fontSize: 17,
                        height: 1.6,
                        color: data.accentColor.withOpacity(0.9),
                        fontWeight: FontWeight.w400,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(flex: 3),
          ],
        ),
      ),
    );
  }

  Widget _buildDot(int index) {
    final currentPageData = _pages[_currentPage];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      height: 8,
      width: _currentPage == index ? 24 : 8,
      decoration: BoxDecoration(
        color: _currentPage == index
            ? currentPageData.accentColor
            : currentPageData.accentColor.withOpacity(0.3),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

class OnboardingData {
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final Color primaryColor;
  final Color secondaryColor;
  final Color accentColor;
  final Color backgroundColor;

  OnboardingData({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
    required this.backgroundColor,
  });
}