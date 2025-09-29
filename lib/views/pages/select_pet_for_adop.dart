import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:refq_app/views/pages/Adoption_page.dart';
import 'custom_top_bar.dart';
import 'custom_bottom_nav_bar.dart';
import 'pet_card.dart';
import 'package:refq_app/views/pages/pet.dart';

const _kNavy = Color(0xFF0C1B4D);

class SelectPetForAdop extends StatefulWidget {
  final String currentUserId;

  const SelectPetForAdop({required this.currentUserId, Key? key})
      : super(key: key);

  @override
  _SelectPetForAdopState createState() => _SelectPetForAdopState();
}

class _SelectPetForAdopState extends State<SelectPetForAdop> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final Set<String> _selectedPetIds = {};

  /// Update all selected pets in a batch and navigate to AdoptionPage
  Future<void> _offerPetsForAdoption() async {
    if (_selectedPetIds.isEmpty) return;

    final batch = _db.batch();

    for (var petId in _selectedPetIds) {
      final docRef = _db.collection('pets').doc(petId);
      batch.update(docRef, {'isForAdoption': true});
    }

    await batch.commit();

    // Show success message
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pets successfully added for adoption!'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );

    // Delay so user can see the message
    await Future.delayed(const Duration(seconds: 2));

    // Navigate to AdoptionPage after showing the message
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => AdoptionPage(userId: widget.currentUserId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const PreferredSize(
        preferredSize: Size.fromHeight(56),
        child: CustomTopBar(title: "Select Your Pet"),
      ),
      bottomNavigationBar: CustomBottomNavBar(
        currentUserId: widget.currentUserId,
        currentPage: NavBarPage.none,
      ),
      body: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: _kNavy),
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        AdoptionPage(userId: widget.currentUserId),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _db
                  .collection('pets')
                  .where('ownerId', isEqualTo: widget.currentUserId)
                  .where('isForAdoption', isEqualTo: false)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data!.docs;
                if (docs.isEmpty) {
                  return const Center(child: Text('No available pets.'));
                }

                final pets = docs
                    .map((d) =>
                    Pet.fromMap(d.id, d.data() as Map<String, dynamic>))
                    .toList();

                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    mainAxisExtent: 280,
                  ),
                  itemCount: pets.length,
                  itemBuilder: (context, index) {
                    final pet = pets[index];
                    final isSelected = _selectedPetIds.contains(pet.id);

                    return Stack(
                      children: [
                        PetCard(
                          pet: pet,
                          bgColor: Colors.white,
                          onTap: () {
                            setState(() {
                              if (isSelected) {
                                _selectedPetIds.remove(pet.id);
                              } else {
                                _selectedPetIds.add(pet.id);
                              }
                            });
                          },
                        ),
                        if (isSelected)
                          const Positioned(
                            top: 10,
                            right: 10,
                            child: Icon(Icons.check_circle,
                                color: Colors.green, size: 28),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0C1B4D), Color(0xFF3A4F9A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ElevatedButton(
                onPressed:
                _selectedPetIds.isNotEmpty ? _offerPetsForAdoption : null,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                ),
                child: const Text(
                  'Add for Adoption',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}