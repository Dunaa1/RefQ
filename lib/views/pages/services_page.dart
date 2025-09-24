import 'package:flutter/material.dart';
import 'custom_top_bar.dart';
import 'custom_bottom_nav_bar.dart';

// Services Page
class ServicesPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Reusable top bar
          CustomTopBar(title: 'Services'),

          // Main content
          Expanded(
            child: Container(
              color: Colors.white,
              child: Column(
                children: [
                  // Service Categories
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 30),
                    child: Column(
                      children: [
                        ServiceBox(
                          title: 'Adoption',
                          icon: Icons.flutter_dash,
                          onTap: () {
                            print('Adoption tapped');
                          },
                        ),
                        SizedBox(height: 40),
                        ServiceBox(
                          title: 'Boarding Service',
                          icon: Icons.pets,
                          onTap: () {
                            print('Boarding Service tapped');
                          },
                        ),
                      ],
                    ),
                  ),

                  // Placeholder for other content
                  Expanded(
                    child: Center(
                      child: Text(
                        'Main Content Area',
                        style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: CustomBottomNavBar(), // Reusable bottom nav
    );
  }
}

// ServiceBox widget (modular and reusable)
class ServiceBox extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const ServiceBox({
    Key? key,
    required this.title,
    required this.icon,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 200,
        height: 140,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            // Main box
            Positioned(
              top: 25,
              child: Container(
                width: 200,
                height: 100,
                decoration: BoxDecoration(
                  color: Color(0xFFFFEB99),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.2),
                      spreadRadius: 2,
                      blurRadius: 5,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Padding(
                  padding: EdgeInsets.only(top: 30),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFFD700),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.pets, color: Color(0xFFFFD700).withOpacity(0.3), size: 16),
                          SizedBox(width: 8),
                          Icon(Icons.pets, color: Color(0xFFFFD700).withOpacity(0.3), size: 16),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Overlapping icon
            Positioned(
              top: 0,
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.black,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 30,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
