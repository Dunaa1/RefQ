import 'package:flutter/material.dart';

class ServiceCard extends StatefulWidget {
  final String title;
  final String imageAsset;
  final Color textColor;
  final Color pawColor;
  final VoidCallback? onTap;

  const ServiceCard({
    Key? key,
    required this.title,
    required this.imageAsset,
    this.textColor = const Color(0xFF0C1B4D),
    this.pawColor = const Color(0xFF64ADEF),
    this.onTap,
  }) : super(key: key);

  @override
  State<ServiceCard> createState() => _ServiceCardState();
}

class _ServiceCardState extends State<ServiceCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();

    // Horizontal wobble animation (welcome motion)
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _animation = Tween<double>(begin: 0, end: 15).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    // Play animation once: left → right → center
    _controller.forward().then((_) => _controller.reverse());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (widget.onTap != null) widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: _handleTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Card with gradient
            Container(
              height: 250,
              width: 320,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF64ADEF),
                    Color(0xFF0C1B4D),
                    Color(0xFF64ADEF),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                widget.title,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 22,
                  color: widget.textColor,
                ),
              ),
            ),

            // Pet image with welcome wobble
            AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                return Positioned(
                  top: -50,
                  left: 0,
                  right: 0,
                  child: Transform.translate(
                    offset: Offset(_animation.value, 0),
                    child: Center(
                      child: SizedBox(
                        width: 120,
                        height: 120,
                        child: Image.asset(
                          widget.imageAsset,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
