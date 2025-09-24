import 'package:flutter/material.dart';
import 'welcome_page.dart'; // Make sure to import your WelcomePage

class CustomTopBar extends StatelessWidget {
  final String title;

  const CustomTopBar({Key? key, required this.title}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).padding.top + 80,
      decoration: BoxDecoration(
        color: Color(0xFFC2EBFF), // Light blue
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(25),
          bottomRight: Radius.circular(25),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Left side - Logout icon
              IconButton(
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (context) => WelcomePage()),
                  );
                },
                icon: Icon(
                  Icons.logout,
                  color: Color(0xFF64ADEF), // Blue
                  size: 28,
                ),
              ),

              // Center - Title (dynamic)
              Text(
                title,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFFFD700), // Yellow
                ),
              ),

              // Right side - Notification and chat icons
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () {
                      // Handle notification tap
                    },
                    icon: Icon(
                      Icons.notifications,
                      color: Color(0xFF64ADEF), // Blue
                      size: 28,
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      // Handle chat tap
                    },
                    icon: Icon(
                      Icons.chat_bubble_outline,
                      color: Color(0xFF64ADEF), // Blue
                      size: 28,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
