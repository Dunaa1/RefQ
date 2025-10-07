import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'boarding_service.dart';
import 'adoption_page.dart';
import 'custom_top_bar.dart';
import 'custom_bottom_nav_bar.dart';
import 'pet_sitter_info_page.dart';
import 'service_card.dart';

class ServicesPage extends StatefulWidget {
  final String currentUserId;

  const ServicesPage({Key? key, required this.currentUserId}) : super(key: key);

  @override
  State<ServicesPage> createState() => _ServicesPageState();
}

class _ServicesPageState extends State<ServicesPage> {
  bool isPetSitter = false;

  @override
  void initState() {
    super.initState();
    _checkIfPetSitter();
  }

  // Check if the current user is a pet sitter and if their pet sitter document is empty
  Future<void> _checkIfPetSitter() async {
    // Fetch the user data from the 'users' collection
    final userDoc = await FirebaseFirestore.instance.collection('users').doc(widget.currentUserId).get();
    final userData = userDoc.data();

    // Check if the user is a pet sitter
    if (userData != null && userData['is_pet_sitter'] == true) {
      // If the user is a pet sitter, check if they have a document in the petSitter collection
      final petSitterQuery = await FirebaseFirestore.instance
          .collection('petSitter')
          .where('user_id', isEqualTo: widget.currentUserId) // Check for user_id in petSitter collection
          .get();

      // If no document exists with the current user's user_id, show the dialog
      if (petSitterQuery.docs.isEmpty) {
        setState(() {
          isPetSitter = true;
        });
        _showPetSitterDialog();
      }
    }
  }

  // Show the pop-up dialog for pet sitters
  void _showPetSitterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Complete Your Pet Sitter Info"),
        content: const Text("Please complete your pet sitter information."),
        actions: [
          TextButton(
            onPressed: () async {
              // Update is_pet_sitter to false when user clicks Skip
              try {
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(widget.currentUserId)
                    .update({'is_pet_sitter': false});

                setState(() {
                  isPetSitter = false;
                });

                if (mounted) {
                  Navigator.pop(context); // Close the dialog
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                        'Pet Sitter status has been disabled',
                        style: TextStyle(color: Colors.white),
                      ),
                      backgroundColor: Colors.grey[700],
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      duration: const Duration(seconds: 3),
                    ),
                  );
                }
              } catch (e) {
                print('Error updating pet sitter status: $e');
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text("Skip"),
          ),
          // Custom gradient button
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close the dialog
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PetSitterInfoPage(userId: widget.currentUserId),
                ),
              );
            },
            child: Ink(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0C1B4D), Color(0xFF3A4F9A)], // Gradient colors
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: const Text(
                  "Continue",
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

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
                    // Adoption Service Card
                    ServiceCard(
                      title: 'Adoption',
                      imageAsset: 'assets/images/bird.png',
                      textColor: Colors.white, // Set text color to white
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AdoptionPage(userId: widget.currentUserId),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 30),

                    // Boarding Service Card
                    ServiceCard(
                      title: 'Boarding Service',
                      imageAsset: 'assets/images/cat.png',
                      textColor: Colors.white, // Set text color to white
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => BoardingServicePage(userId: widget.currentUserId),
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
      bottomNavigationBar: CustomBottomNavBar(
        currentUserId: widget.currentUserId,
        currentPage: NavBarPage.services,
      ),
    );
  }
}