import 'package:flutter/material.dart';
import 'custom_top_bar.dart';
import 'custom_bottom_nav_bar.dart';
import 'service_card.dart';
import 'adoption_page.dart'; // Your Firebase-connected AdoptionPage

class ServicesPage extends StatelessWidget {
  final String currentUserId;

  const ServicesPage({Key? key, required this.currentUserId}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          CustomTopBar(title: 'Services'),

          Expanded(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20), // Increased left padding
              child: Center( // Center the content on the screen
                child: ListView(
                  children: [
                    ServiceCard(
                      title: 'Adoption',
                      imageAsset: 'assets/images/bird.png',
                      bgColor: Color(0xFFFFE9C2), // Lighter yellow background
                      textColor: Color(0xFFF9D03A), // Text color set to yellow
                      onTap: () {
                        // Navigate to AdoptionPage, passing the userId
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AdoptionPage(userId: currentUserId),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 30), // More space between boxes

                    const ServiceCard(
                      title: 'Boarding Service',
                      imageAsset: 'assets/images/cat.png',
                      bgColor: Color(0xFFFFE9C2), // Lighter yellow background
                      textColor: Color(0xFFF9D03A), // Text color set to yellow
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: CustomBottomNavBar(currentUserId:currentUserId),
    );
  }
}