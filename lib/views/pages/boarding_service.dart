import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:refq_app/views/pages/pet_sitter_models.dart';

import '../widgets/pet_sitter_card.dart';
import '../widgets/pet_sitter_details.dart';

class BoardingServicePage extends StatefulWidget {
  final String userId;

  const BoardingServicePage({super.key, required this.userId});

  @override
  State<BoardingServicePage> createState() => _BoardingServicePageState();
}

class _BoardingServicePageState extends State<BoardingServicePage> {
  List<PetSitter> petSitters = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    _loadPetSitters();
  }

  // Load pet sitters data from Firestore
  Future<void> _loadPetSitters() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final FirebaseFirestore firestore = FirebaseFirestore.instance;

      // Query users collection for pet sitters
      QuerySnapshot userSnapshot = await firestore
          .collection('users')
          .where('is_pet_sitter', isEqualTo: true)
          .get();

      List<PetSitter> loadedSitters = [];

      for (var userDoc in userSnapshot.docs) {
        String userId = userDoc.id;
        Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;

        // Get corresponding petSitter document
        DocumentSnapshot petSitterDoc = await firestore
            .collection('petSitter')
            .doc(userId)
            .get();

        if (petSitterDoc.exists) {
          Map<String, dynamic> petSitterData =
          petSitterDoc.data() as Map<String, dynamic>;

          // Create PetSitter object
          PetSitter sitter = PetSitter.fromFirestore(
            userId: userId,
            userData: userData,
            petSitterData: petSitterData,
          );

          loadedSitters.add(sitter);
        }
      }

      setState(() {
        petSitters = loadedSitters;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = 'Error loading pet sitters: $e';
        isLoading = false;
      });
      print('Error loading pet sitters: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Pet Boarding Service',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: Colors.grey[200],
            height: 1,
          ),
        ),
      ),
      body: isLoading
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : errorMessage != null
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red[400],
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                errorMessage!,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadPetSitters,
              child: const Text('Retry'),
            ),
          ],
        ),
      )
          : petSitters.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.pets,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No pet sitters available',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _loadPetSitters,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: petSitters.length,
          itemBuilder: (context, index) {
            return PetSitterCard(
              sitter: petSitters[index],
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PetSitterDetailPage(
                      sitter: petSitters[index],
                      userId: widget.userId,
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}