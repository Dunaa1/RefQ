import 'package:flutter/material.dart';

class ServiceCard extends StatelessWidget {
  final String title;
  final String imageAsset;
  final Color textColor;
  final Color pawColor;
  final VoidCallback? onTap;

  const ServiceCard({
    Key? key,
    required this.title,
    required this.imageAsset,
    this.textColor = const Color(0xFF0C1B4D), // navy text
    this.pawColor = const Color(0xFF64ADEF), // light blue paw
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap ?? () => debugPrint('$title tapped'),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Card with gradient background
            Container(
              height: 250,
              width: 320,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFC2EBFF), // very light blue
                    Color(0xFF64ADEF), // brighter blue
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
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 22,
                  color: textColor,
                ),
              ),
            ),

            // Pet image at top center
            Positioned(
              top: -50,
              left: 0,
              right: 0,
              child: Center(
                child: SizedBox(
                  width: 120,
                  height: 120,
                  child: Image.asset(
                    imageAsset,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),

            // Paw icon
            Positioned(
              bottom: 10,
              right: 10,
              child: Transform.rotate(
                angle: 0.3,
                child: Icon(
                  Icons.pets,
                  color: pawColor,
                  size: 60,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
