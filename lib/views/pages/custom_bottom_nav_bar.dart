import 'package:flutter/material.dart';
import 'package:refq_app/views/pages/user_profile_view.dart';
import 'package:refq_app/views/pages/services_page.dart';

class CustomBottomNavBar extends StatelessWidget {
  final String? currentUserId;

  const CustomBottomNavBar({this.currentUserId, Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0C1B4D), Color(0xFF3A4F9A)], // light blue gradient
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
                if (currentUserId != null) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          ServicesPage(currentUserId: currentUserId!),
                    ),
                  );
                }
              },
              icon: const Icon(
                Icons.menu,
                color: Colors.white,
                size: 38,
              ),
            ),

            // Location placeholder (you can connect later)
            IconButton(
              onPressed: () {
                // TODO: implement location navigation
              },
              icon: const Icon(
                Icons.location_on,
                color: Colors.white,
                size: 38,
              ),
            ),

            // Wallet placeholder (you can connect later)
            IconButton(
              onPressed: () {
                // TODO: implement wallet navigation
              },
              icon: const Icon(
                Icons.account_balance_wallet,
                color: Colors.white,
                size: 38,
              ),
            ),

            // Profile Page
            IconButton(
              onPressed: () {
                if (currentUserId != null) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          ProfilePage(currentUserId: currentUserId!),
                    ),
                  );
                }
              },
              icon: const Icon(
                Icons.person,
                color: Colors.white,
                size: 38,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
