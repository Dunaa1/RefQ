import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:refq_app/views/pages/adoption_page.dart';

class SelectPetForAdop extends StatefulWidget {
  final String currentUserId;

  const SelectPetForAdop({required this.currentUserId, Key? key})
      : super(key: key);

  @override
  _SelectPetForAdopState createState() => _SelectPetForAdopState();
}

class _SelectPetForAdopState extends State<SelectPetForAdop> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Store selected pets
  final Set<String> _selectedPetIds = {};

  Future<void> _offerPetsForAdoption() async {
    if (_selectedPetIds.isNotEmpty) {
      // Update all selected pets
      for (var petId in _selectedPetIds) {
        await _db.collection('pets').doc(petId).update({
          'isForAdoption': true,
        });
      }

      // Navigate to Adoption page
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => Adoption_page(userId: widget.currentUserId),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Select Pet(s) for Adoption')),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _db
                  .collection('pets')
                  .where('ownerId', isEqualTo: widget.currentUserId)
                  .where('isForAdoption', isEqualTo: false) // ✅ filter only not adopted
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data!.docs;
                if (docs.isEmpty) {
                  return const Center(child: Text('No available pets.'));
                }

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final pet = docs[index];
                    final data = pet.data() as Map<String, dynamic>;

                    return CheckboxListTile(
                      title: Text(data['Name'] ?? ''),
                      subtitle: Text(
                          'Species: ${data['species'] ?? ''} | Adoption: ${data['isForAdoption'] == true ? "Yes" : "No"}'),
                      value: _selectedPetIds.contains(pet.id),
                      onChanged: (selected) {
                        setState(() {
                          if (selected == true) {
                            _selectedPetIds.add(pet.id);
                          } else {
                            _selectedPetIds.remove(pet.id);
                          }
                        });
                      },
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton(
              onPressed:
              _selectedPetIds.isNotEmpty ? _offerPetsForAdoption : null,
              child: const Text('Add for Adoption'),
            ),
          ),
        ],
      ),
    );
  }
}
