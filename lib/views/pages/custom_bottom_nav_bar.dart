import 'package:flutter/material.dart';
import 'dart:math' as math;

import 'package:refq_app/views/pages/user_profile_view.dart';

class CustomBottomNavBar extends StatelessWidget {
  final String? currentUserId;
  CustomBottomNavBar({this.currentUserId});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: Color(0xFFC2EBFF), // Light blue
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
                    color: Color(0xFF64ADEF), // Yellow
                    size: 32,
                  ),
                ),
                IconButton(
                  onPressed: () {},
                  icon: Icon(
                    Icons.location_on,
                    color: Color(0xFF64ADEF), // Blue
                    size: 32,
                  ),
                ),
                IconButton(
                  onPressed: () {},
                  icon: Icon(
                    Icons.account_balance_wallet,
                    color: Color(0xFF64ADEF), // Blue
                    size: 32,
                  ),
                ),
                IconButton(
                  onPressed: () {
                    if (currentUserId != null) { // only navigate if ID is available
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ProfilePage(currentUserId: currentUserId!),
                        ),
                      );
                    } else {
                      // Optionally show a message or do nothing
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("User not logged in")),
                      );
                    }
                  },
                  icon: Icon(
                    Icons.person,
                    color: Color(0xFF64ADEF),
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