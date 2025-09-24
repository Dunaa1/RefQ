import 'package:flutter/material.dart';

class ServiceCard extends StatelessWidget {
  final String title;
  final String imageAsset;
  final Color bgColor;
  final Color textColor;
  final VoidCallback? onTap;

  const ServiceCard({
    Key? key,
    required this.title,
    required this.imageAsset,
    this.bgColor = const Color(0xFFFFE9C2), // Lighter yellow background
    this.textColor = const Color(0xFFF9D03A), // Yellow text color
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap ?? () => print('$title tapped'),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Card rectangle (vertical shape)
            Container(
              height: 250, // Adjusted height
              width: 320,  // Increased card width
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              alignment: Alignment.center, // Center the text inside the card
              child: Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 22, // Increased text size
                  color: textColor, // Set text color to yellow
                ),
              ),
            ),

            // Pet image at the top center (partially outside the card)
            Positioned(
              top: -50, // Move the image outside of the card
              left: 110, // Center horizontally based on the width
              child: SizedBox(
                width: 120, // Increased image size
                height: 120, // Increased image size
                child: Image.asset(
                  imageAsset,
                  fit: BoxFit.contain,
                ),
              ),
            ),

            // Paw icon at the bottom right (larger and rotated)
            Positioned(
              bottom: 10,
              right: 10,
              child: Transform.rotate(
                angle: 0.3, // Slight rotation for the right paw print
                child: Icon(
                  Icons.pets, // Paw print icon
                  color: Color(0xFFF9D03A), // Yellow paw color
                  size: 60, // Larger paw print
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
