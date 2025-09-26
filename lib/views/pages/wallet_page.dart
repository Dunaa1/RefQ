import 'package:flutter/material.dart';
import 'package:refq_app/views/pages/custom_top_bar.dart';
import 'package:refq_app/views/pages/custom_bottom_nav_bar.dart';

class WalletPage extends StatelessWidget {
  final String userId;
  const WalletPage({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const PreferredSize(
        preferredSize: Size.fromHeight(56),
        child: CustomTopBar(title: 'Wallet'),
      ),
      body: Center(
        child: Text(
          "Wallet Page (User: $userId) – coming soon!",
          style: const TextStyle(fontSize: 18),
        ),
      ),
      bottomNavigationBar: CustomBottomNavBar(
        currentUserId: userId,
        currentPage: NavBarPage.wallet, // Highlights wallet icon in yellow
      ),
    );
  }
}
