import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:refq_app/views/pages/Adoption_page.dart';
import 'custom_top_bar.dart';
import 'custom_bottom_nav_bar.dart';

const _kNavy = Color(0xFF0C1B4D);
const kBabyBlue = Color(0xFFC2EBFF);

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

  /// Only updates pets when the user clicks the "Add for Adoption" button
  Future<void> _offerPetsForAdoption() async {
    if (_selectedPetIds.isNotEmpty) {
      for (var petId in _selectedPetIds) {
        await _db.collection('pets').doc(petId).update({'isForAdoption': true});
      }
      // Navigate to AdoptionPage after updating
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => AdoptionPage(userId: widget.currentUserId),
        ),
      );
    }
  }

  // Added the same age formatting function from PetCard
  static String _prettyAge(int months) {
    final y = months ~/ 12, m = months % 12;
    if (y > 0 && m == 0) return '${y}yr';
    if (y > 0) return '${y}yr ${m}mo';
    return '${m}mo';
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
        currentPage: NavBarPage.none, // no icon highlighted on this page
      ),
      body: Column(
        children: [
          // ⬅️ Back Arrow under the top bar - just navigates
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

          // Pets Grid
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

                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    mainAxisExtent: 280,
                  ),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final pet = docs[index];
                    final data = pet.data() as Map<String, dynamic>;
                    final isSelected = _selectedPetIds.contains(pet.id);

                    final url = (data['imageUrl'] ?? '').toString().trim();
                    final hasImage = url.isNotEmpty;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedPetIds.remove(pet.id);
                          } else {
                            _selectedPetIds.add(pet.id);
                          }
                        });
                      },
                      child: Stack(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withAlpha(18),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                              border: Border.all(
                                color: isSelected ? Colors.blue : Colors.black12,
                                width: isSelected ? 2 : 0.8,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(18)),
                                    child: hasImage
                                        ? Image.network(
                                      url,
                                      fit: BoxFit.cover,
                                      filterQuality: FilterQuality.high,
                                      errorBuilder: (_, __, ___) =>
                                          _placeholder(),
                                      loadingBuilder: (c, w, p) =>
                                      p == null
                                          ? w
                                          : const Center(
                                          child:
                                          CircularProgressIndicator(
                                              strokeWidth: 2)),
                                    )
                                        : _placeholder(),
                                  ),
                                ),
                                Container(height: 2, color: kBabyBlue),
                                Container(
                                  height: 60,
                                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                                  color: Colors.white,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          data['Name'] ?? 'Unknown',
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13,
                                            color: _kNavy,
                                            height: 1.1,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Wrap(
                                          alignment: WrapAlignment.center,
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: [
                                            if (data['breed'] != null && data['breed'].toString().isNotEmpty)
                                              _Chip(text: data['breed']),
                                            if (data['age'] != null)
                                              _Chip(text: _prettyAge(data['age'])),
                                            if (data['gender'] != null)
                                              _Chip(text: data['gender']),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            const Positioned(
                              top: 10,
                              right: 10,
                              child:
                              Icon(Icons.check_circle, color: Colors.green, size: 28),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // Adoption Button with Gradient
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

  Widget _placeholder() {
    return Container(
      color: Colors.white,
      alignment: Alignment.center,
      child: const Icon(Icons.pets, size: 40, color: _kNavy),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  const _Chip({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: kBabyBlue,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _kNavy.withAlpha(38), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: kBabyBlue,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: _kNavy,
              height: 1.0,
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
    );
  }
}