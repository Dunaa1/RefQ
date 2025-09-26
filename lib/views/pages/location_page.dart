import 'package:flutter/material.dart';
import 'package:refq_app/views/pages/custom_top_bar.dart';
import 'package:refq_app/views/pages/custom_bottom_nav_bar.dart';

class LocationPage extends StatelessWidget {
  final String userId;
  const LocationPage({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const PreferredSize(
        preferredSize: Size.fromHeight(56),
        child: CustomTopBar(title: 'Map'),
      ),
      body: Center(
        child: Text(
          "Location Page (User: $userId) – coming soon!",
          style: const TextStyle(fontSize: 18),
        ),
      ),
      bottomNavigationBar: CustomBottomNavBar(
        currentUserId: userId,
        currentPage: NavBarPage.location, // Highlights location icon in yellow
      ),
    );
  }
}
