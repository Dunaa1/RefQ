import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:refq_app/views/pages/pet.dart';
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

  late final Stream<List<Pet>> _petsStream = FirebaseFirestore.instance
      .collection('pets')
      .where('isForAdoption', isEqualTo: true)
      .limit(100)
      .snapshots()
      .map((snap) => snap.docs
      .map((d) => Pet.fromMap(d.id, d.data()))
      .toList());

  bool get _isFiltering => _species != null;
  String get _currentFiltersLabel =>
      _species == null ? 'Filter pet' : _titleCase(_species!);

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
        onClear: () {
          setState(() => _species = null);
          Navigator.pop(context);
        },
        onApply: (species) {
          setState(() => _species = species); // species يجي lowercase من الشيت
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
      appBar: AppBar(
        title: Center( child: Text(
          'Adoption',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,

          ),
        ),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF64ADEF),
                Color(0xFFC2EBFF),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),

      ),

      bottomNavigationBar: CustomBottomNavBar(
        currentUserId: widget.userId,
        currentPage: NavBarPage.none,
      ),

      // داخل build في AdoptionPage
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                // حتى هنا نعرض صف الفلتر + عداد 0 لو حبيت
                return Column(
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
                                  _currentFiltersLabel,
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
                        const CountPill(count: 0),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Expanded(
                      child: Center(child: Text('No pets for adoption yet.')),
                    ),
                  ],
                );
              }

              final pets = _applyFilters(all);       // ← هنا الفلترة
              final count = pets.length;             // ← وهنا العداد

              if (pets.isEmpty) {
                return Column(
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
                                  _currentFiltersLabel,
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
                        CountPill(count: count), // = 0 هنا
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Expanded(
                      child: Center(child: Text('No results match filters')),
                    ),
                  ],
                );
              }

              const palette = [kPurple, kOrange, kBabyBlue, kGreen];

              return Column(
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
                                _currentFiltersLabel,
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
                      CountPill(count: count), // ← الآن يتحدث فورًا بعد أي setState
                    ],
                  ),

                  const SizedBox(height: 12),

                  Expanded(
                    child: GridView.builder(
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
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),


      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 30),
        child: FloatingActionButton(
          backgroundColor: kNavy,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SelectPetForAdop(currentUserId: widget.userId),
              ),
            );
          },
          child: const Icon(Icons.add, size: 40, color: Colors.white),
        ),
      ),
    );
  }

  String _titleCase(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();
}
