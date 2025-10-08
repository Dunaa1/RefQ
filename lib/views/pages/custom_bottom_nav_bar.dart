import 'package:flutter/material.dart';
import 'package:refq_app/views/pages/user_profile_view.dart';
import 'package:refq_app/views/pages/services_page.dart';
import 'package:refq_app/views/pages/location_page.dart';
import 'package:refq_app/views/pages/wallet_page_bookings.dart';
import 'package:refq_app/views/pages/requests_page.dart';

enum NavBarPage { none, services, location, requests, wallet, profile }

class CustomBottomNavBar extends StatelessWidget {
  final String? currentUserId;
  final NavBarPage currentPage;

  const CustomBottomNavBar({
    this.currentUserId,
    required this.currentPage,
    Key? key,
  }) : super(key: key);

  Color _iconColor(NavBarPage page) {
    return page == currentPage ? Colors.yellow : const Color(0xFF0C1B4D); // navy
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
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
            topLeft: Radius.circular(25),
            topRight: Radius.circular(25),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 8,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Services Page
            IconButton(
              onPressed: () {
                if (currentUserId != null &&
                    currentPage != NavBarPage.services) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          ServicesPage(currentUserId: currentUserId!),
                    ),
                  );
                }
              },
              icon: Icon(
                Icons.menu,
                color: _iconColor(NavBarPage.services),
                size: 38,
              ),
            ),

            // Requests Page
            IconButton(
              onPressed: () {
                if (currentUserId != null &&
                    currentPage != NavBarPage.requests) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          RequestsPage(currentUserId: currentUserId!),
                    ),
                  );
                }
              },
              icon: Icon(
                Icons.assignment,
                color: _iconColor(NavBarPage.requests),
                size: 38,
              ),
            ),

            // Location Page (CENTER)
            IconButton(
              onPressed: () {
                if (currentUserId != null &&
                    currentPage != NavBarPage.location) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          LocationPage(userId: currentUserId!),
                    ),
                  );
                }
              },
              icon: Icon(
                Icons.location_on,
                color: _iconColor(NavBarPage.location),
                size: 38,
              ),
            ),

            // Wallet Page
            IconButton(
              onPressed: () {
                if (currentUserId != null &&
                    currentPage != NavBarPage.wallet) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          WalletPage(userId: currentUserId!),
                    ),
                  );
                }
              },
              icon: Icon(
                Icons.account_balance_wallet,
                color: _iconColor(NavBarPage.wallet),
                size: 38,
              ),
            ),

            // Profile Page
            IconButton(
              onPressed: () {
                if (currentUserId != null &&
                    currentPage != NavBarPage.profile) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          ProfilePage(currentUserId: currentUserId!),
                    ),
                  );
                }
              },
              icon: Icon(
                Icons.person,
                color: _iconColor(NavBarPage.profile),
                size: 38,
              ),
            ),
          ],
        ),
      ),
    );
  }
}