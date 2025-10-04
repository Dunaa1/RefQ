import 'package:flutter/material.dart';
import 'package:refq_app/views/pages/boarding_service.dart';
import 'custom_top_bar.dart';
import 'custom_bottom_nav_bar.dart';
import 'service_card.dart';
import 'adoption_page.dart';

class ServicesPage extends StatelessWidget {
  final String currentUserId;

  const ServicesPage({Key? key, required this.currentUserId}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const CustomTopBar(title: 'Services'),

          Expanded(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
              child: Center(
                child: ListView(
                  children: [
                    ServiceCard(
                      title: 'Adoption',
                      imageAsset: 'assets/images/bird.png',
                      textColor: Colors.white, // Set text color to white
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AdoptionPage(userId: currentUserId),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 30),

                    ServiceCard(
                      title: 'Boarding Service',
                      imageAsset: 'assets/images/cat.png',
                      textColor: Colors.white, // Set text color to white
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => BoardingServicePage(userId: currentUserId),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      // Pass the active page to highlight it
      bottomNavigationBar: CustomBottomNavBar(
        currentUserId: currentUserId,
        currentPage: NavBarPage.services,
      ),
    );
  }
}
