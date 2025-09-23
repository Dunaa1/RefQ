import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:refq_app/views/pages/adoption_page.dart';

class SelectPetForAdop extends StatefulWidget {
  final String currentUserId;

  SelectPetForAdop({required this.currentUserId});

  @override
  _SelectPetForAdopState createState() => _SelectPetForAdopState();
}

class _SelectPetForAdopState extends State<SelectPetForAdop> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  DocumentSnapshot? _selectedPet;

  void _offerPetForAdoption() async {
    if (_selectedPet != null) {
      await _db.collection('pets').doc(_selectedPet!.id).update({
        'isForAdoption': true,
      });

      // Navigate to AdoptionPage
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => AdoptionPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Select Pet for Adoption')),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _db
                  .collection('pets')
                  .where('ownerId', isEqualTo: widget.currentUserId)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data!.docs;
                if (docs.isEmpty) {
                  return Center(child: Text('No pets added yet.'));
                }

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final pet = docs[index];
                    final data = pet.data() as Map<String, dynamic>;
                    return ListTile(
                      title: Text(data['Name'] ?? ''),
                      subtitle: Text(
                          'Species: ${data['species'] ?? ''} | Adoption: ${data['isForAdoption'] == true ? "Yes" : "No"}'),
                      leading: Radio<DocumentSnapshot>(
                        value: pet,
                        groupValue: _selectedPet,
                        onChanged: (value) {
                          setState(() {
                            _selectedPet = value;
                          });
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton(
              onPressed: _selectedPet != null ? _offerPetForAdoption : null,
              child: Text('Add for Adoption'),
            ),
          ),
        ],
      ),
    );
  }
}
