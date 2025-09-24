import 'package:flutter/material.dart';
import 'dart:math' as math;

class CustomBottomNavBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: Color(0xFFADD8E6), // Light blue
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(25),
          topRight: Radius.circular(25),
        ),
      ),
      child: Stack(
        children: [
          // Left paw icon
          Positioned(
            top: 10,
            left: 10,
            child: Transform.rotate(
              angle: -0.3, // Rotate slightly counter-clockwise
              child: Icon(
                Icons.pets,
                color: Color(0xFF87CEEB),
                size: 30,
              ),
            ),
          ),

          // Right paw icon
          Positioned(
            top: 10,
            right: 10,
            child: Transform.rotate(
              angle: 0.3, // Rotate slightly clockwise
              child: Icon(
                Icons.pets,
                color: Color(0xFF87CEEB),
                size: 30,
              ),
            ),
          ),

          // Navigation icons
          Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  onPressed: () {},
                  icon: Icon(
                    Icons.menu,
                    color: Color(0xFFFFD700), // Yellow
                    size: 32,
                  ),
                ),
                IconButton(
                  onPressed: () {},
                  icon: Icon(
                    Icons.location_on,
                    color: Color(0xFF1E90FF), // Blue
                    size: 32,
                  ),
                ),
                IconButton(
                  onPressed: () {},
                  icon: Icon(
                    Icons.account_balance_wallet,
                    color: Color(0xFF1E90FF), // Blue
                    size: 32,
                  ),
                ),
                IconButton(
                  onPressed: () {},
                  icon: Icon(
                    Icons.person,
                    color: Color(0xFF1E90FF), // Blue
                    size: 32,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
