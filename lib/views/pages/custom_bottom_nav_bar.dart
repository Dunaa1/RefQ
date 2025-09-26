import 'package:flutter/material.dart';
import 'package:refq_app/views/pages/user_profile_view.dart';
import 'package:refq_app/views/pages/services_page.dart';

enum NavBarPage { none,services, location, wallet, profile }

class CustomBottomNavBar extends StatelessWidget {
  final String? currentUserId;
  final NavBarPage currentPage; // NEW: current active page

  const CustomBottomNavBar({
    this.currentUserId,
    required this.currentPage,
    Key? key,
  }) : super(key: key);

  Color _iconColor(NavBarPage page) {
    // Highlight the icon if it's the current page
    return page == currentPage ? Colors.yellow : Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0C1B4D), Color(0xFF3A4F9A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(25),
          topRight: Radius.circular(25),
        ),
      ),
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Services Page (Menu)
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

            // Location placeholder
            IconButton(
              onPressed: () {
                // TODO: implement location navigation
              },
              icon: Icon(
                Icons.location_on,
                color: _iconColor(NavBarPage.location),
                size: 38,
              ),
            ),

            // Wallet placeholder
            IconButton(
              onPressed: () {
                // TODO: implement wallet navigation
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
