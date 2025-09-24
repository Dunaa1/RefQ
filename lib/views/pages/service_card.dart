import 'package:flutter/material.dart';

const _kNavy = Color(0xFF0C1B4D);
const _kOrange = Color(0xFFFFE9C2); // same as PetCards

class ServiceCard extends StatelessWidget {
  final String title;
  final String imageAsset;
  final Color bgColor;
  final VoidCallback? onTap;

  const ServiceCard({
    Key? key,
    required this.title,
    required this.imageAsset,
    this.bgColor = _kOrange,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 40), // more space between cards
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap ?? () => print('$title tapped'),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Card rectangle
            Container(
              height: 180,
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
              padding: const EdgeInsets.fromLTRB(16, 60, 16, 16), // top padding for image
              alignment: Alignment.topLeft,
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: _kNavy,
                ),
              ),
            ),

            // Image floating above the card (smaller size)
            Positioned(
              top: -15,
              right: 16,
              child: SizedBox(
                width: 80, // smaller width
                height: 80, // smaller height
                child: Image.asset(
                  imageAsset,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
