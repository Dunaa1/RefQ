import 'package:flutter/material.dart';
import 'package:refq_app/views/pages/user_profile_view.dart';
import 'package:refq_app/views/pages/services_page.dart'; // ✅ Import your ServicesPage

class CustomBottomNavBar extends StatelessWidget {
  final String? currentUserId;

  const CustomBottomNavBar({this.currentUserId, Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0C1B4D), Color(0xFF3A4F9A)], // Navy → lighter navy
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
            // ✅ Menu button -> goes to ServicesPage
            IconButton(
              onPressed: () {
                if (currentUserId != null) {
                  Navigator.push(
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

            IconButton(
              onPressed: () {},
              icon: const Icon(
                Icons.location_on,
                color: Colors.white,
                size: 38,
              ),
            ),
            IconButton(
              onPressed: () {},
              icon: const Icon(
                Icons.account_balance_wallet,
                color: Colors.white,
                size: 38,
              ),
            ),
            IconButton(
              onPressed: () {
                if (currentUserId != null) {
                  Navigator.push(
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
