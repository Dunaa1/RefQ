import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:refq_app/models/pet.dart';
import 'package:refq_app/views/pages/select_pet_for_adop.dart';

import 'package:refq_app/views/pages/filter_sheet.dart';
import 'package:refq_app/views/pages/pet_details_page.dart';
import 'package:refq_app/views/pages/count_pill.dart';
import 'package:refq_app/views/pages/pet_card.dart';
import 'custom_top_bar.dart';
import 'custom_bottom_nav_bar.dart';

const kPurple   = Color(0xFFD8CBF5);
const kOrange   = Color(0xFFFFE9C2);
const kBabyBlue = Color(0xFFC2EBFF);
const kGreen    = Color(0xFFE2F5CB);
const kNavy     = Color(0xFF0C1B4D);

class AdoptionPage extends StatefulWidget {
  final String userId;
  const AdoptionPage({super.key, required this.userId});

  @override
  State<AdoptionPage> createState() => _AdoptionPageState();
}

class _AdoptionPageState extends State<AdoptionPage> {
  String? _species;
  final Set<String> _availableSpecies = {};

  late final Stream<List<Pet>> _petsStream = FirebaseFirestore.instance
      .collection('pets')
      .where('isForAdoption', isEqualTo: true)
      .limit(100)
      .snapshots()
      .map((snap) => snap.docs
      .map((d) => Pet.fromMap(d.id, d.data() as Map<String, dynamic>))
      .toList());

  bool get _isFiltering => _species != null;
  String get _currentFiltersLabel => _species ?? 'Filter pet…';

  List<Pet> _applyFilters(List<Pet> list) {
    return list.where((p) {
      final matchesSpecies =
          _species == null || p.species.toLowerCase() == _species!.toLowerCase();
      return matchesSpecies;
    }).toList();
  }

  void _openFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => FilterSheet(
        species: _species,
        availableSpecies: _availableSpecies.toList()..sort(),
        onClear: () {
          setState(() => _species = null);
          Navigator.pop(context);
        },
        onApply: (species) {
          setState(() => _species = species);
          Navigator.pop(context);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const palette = [kPurple, kOrange, kBabyBlue, kGreen];

    return Scaffold(
      backgroundColor: Colors.white,

      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: const CustomTopBar(title: 'Adoption'),
      ),

      bottomNavigationBar: CustomBottomNavBar(currentUserId: widget.userId),

      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: _openFilterSheet,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: kBabyBlue,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.filter_list, size: 18, color: kNavy),
                          const SizedBox(width: 6),
                          Text(
                            _isFiltering ? _currentFiltersLabel : 'Filter pet…',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: kNavy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  CountPill(
                    countStream: _petsStream.map((all) => _applyFilters(all).length),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              Expanded(
                child: StreamBuilder<List<Pet>>(
                  stream: _petsStream,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snap.hasError) {
                      return Center(child: Text('Error: ${snap.error}'));
                    }
                    final all = snap.data ?? [];
                    if (all.isEmpty) {
                      return const Center(child: Text('No pets for adoption yet.'));
                    }

                    for (final p in all) {
                      final s = p.species.trim();
                      if (s.isNotEmpty) _availableSpecies.add(s);
                    }

                    final pets = _applyFilters(all);
                    if (pets.isEmpty) {
                      return const Center(child: Text('No results match filters'));
                    }

                    return GridView.builder(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        mainAxisExtent: 280,
                      ),
                      itemCount: pets.length,
                      itemBuilder: (_, i) {
                        final bg = palette[i % palette.length];
                        return PetCard(
                          pet: pets[i],
                          bgColor: bg,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PetDetailsPage(pet: pets[i]),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),

      // Floating Action Button (Add Pet Button)
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,  // Move the button to the right corner
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 30), // Adjust the space from the bottom
        child: FloatingActionButton(
          backgroundColor: kNavy, // Button color
          onPressed: () {
            // Navigate to SelectPetForAdop page
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SelectPetForAdop(currentUserId: widget.userId),
              ),
            );
          },
          child: const Icon(Icons.add, size: 40, color: Colors.white), // Plus icon in the middle
        ),
      ),

    );
  }
}
