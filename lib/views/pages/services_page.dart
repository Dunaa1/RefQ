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
              color: Colors.grey[200],
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: ListView(
                children: [
                  ServiceCard(
                    title: 'Adoption',
                    imageAsset: 'assets/images/bird.png',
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
                  const SizedBox(height: 30), // more space between boxes

                  const ServiceCard(
                    title: 'Boarding Service',
                    imageAsset: 'assets/images/cat.png',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: CustomBottomNavBar(),
    );
  }
}
