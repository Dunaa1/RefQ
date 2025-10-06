import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'welcome_page.dart'; // Make sure to import your WelcomePage
import 'package:refq_app/views/pages/notification_center.dart';
class CustomTopBar extends StatelessWidget {
  final String title;

  const CustomTopBar({Key? key, required this.title}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).padding.top + 80,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF64ADEF), // bright sky blue
            Color(0xFFC2EBFF), // very light blue
            Color(0xFF64ADEF), // bright sky blue
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(25),
          bottomRight: Radius.circular(25),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Left side - Logout icon
              IconButton(
                onPressed: () async {
                  try {
                    await FirebaseAuth.instance.signOut();
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (context) => const WelcomePage()),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Logout failed: $e')),
                    );
                  }
                },
                icon: const Icon(
                  Icons.logout,
                  color: Color(0xFF0C1B4D), // ✅ navy
                  size: 28,
                ),
              ),

              // Center - Title
              Text(
                title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0C1B4D), // ✅ navy title
                ),
              ),

              // Right side - Notification and chat icons
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const NotificationsPage()),
                      );
                    },
                    icon: const Icon(
                      Icons.notifications,
                      color: Color(0xFF0C1B4D),
                      size: 28,
                    ),
                  ),

                  IconButton(
                    onPressed: () {},
                    icon: const Icon(
                      Icons.chat_bubble_outline,
                      color: Color(0xFF0C1B4D), // ✅ navy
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
