import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:refq_app/models/pet.dart';
import 'package:refq_app/views/pages/add_pet_button.dart';
import 'package:refq_app/views/pages/filter_sheet.dart';
import 'package:refq_app/views/pages/pet_details_page.dart';
import 'package:refq_app/views/pages/count_pill.dart';
import 'package:refq_app/views/pages/pet_card.dart';

class AdoptionPage extends StatefulWidget {
  final String userId;
  const AdoptionPage({super.key, required this.userId});

  @override
  State<AdoptionPage> createState() => _AdoptionPageState();
}

class _AdoptionPageState extends State<AdoptionPage> {
  // --- حالة الفلاتر ---
  String _nameQuery = '';
  String? _species;
  String? _gender;
  final Set<String> _availableSpecies = {};

  // --- Stream مباشر من Firestore (بدون Repository) ---
  late final Stream<List<Pet>> _petsStream = FirebaseFirestore.instance
      .collection('pets')
      .where('isForAdoption', isEqualTo: true)
      .limit(100)
      .snapshots()
      .map((snap) => snap.docs
      .map((d) => Pet.fromMap(d.id, d.data() as Map<String, dynamic>))
      .toList());

  bool get _isFiltering =>
      _nameQuery.isNotEmpty || _species != null || _gender != null;

  String get _currentFiltersLabel {
    final parts = <String>[];
    if (_nameQuery.isNotEmpty) parts.add('“$_nameQuery”');
    if (_species != null) parts.add(_species!);
    if (_gender != null) parts.add(_gender!);
    return parts.join(' • ');
  }

  List<Pet> _applyFilters(List<Pet> list) {
    return list.where((p) {
      final matchesName =
          _nameQuery.isEmpty || p.name.toLowerCase().contains(_nameQuery.toLowerCase());
      final matchesSpecies =
          _species == null || p.species.toLowerCase() == _species!.toLowerCase();
      final matchesGender =
          _gender == null || p.gender.toLowerCase() == _gender!.toLowerCase();
      return matchesName && matchesSpecies && matchesGender;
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
        nameQuery: _nameQuery,
        species: _species,
        gender: _gender,
        availableSpecies: _availableSpecies.toList()..sort(),
        onClear: () {
          setState(() {
            _nameQuery = '';
            _species = null;
            _gender = null;
          });
          Navigator.pop(context);
        },
        onApply: (name, species, gender) {
          setState(() {
            _nameQuery = name;
            _species = species;
            _gender = gender;
          });
          Navigator.pop(context);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Adoption Page')),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          children: [
            // زر الإضافة
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AddPetButton(currentUserId: widget.userId),
              ),
            ),

            // شريط الفلاتر + العدّاد
            Row(
              children: [
                GestureDetector(
                  onTap: _openFilterSheet,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF6FF),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.filter_list, size: 18),
                        const SizedBox(width: 6),
                        Text(
                          _isFiltering ? _currentFiltersLabel : 'Filter pet…',
                          style: const TextStyle(fontWeight: FontWeight.w600),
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
            const Text('Adopt Pet',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),

            // القائمة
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

                  // اجمع الأنواع المتاحة ديناميكيًا
                  for (final p in all) {
                    final s = p.species.trim();
                    if (s.isNotEmpty) _availableSpecies.add(s);
                  }

                  final pets = _applyFilters(all);
                  if (pets.isEmpty) {
                    return const Center(child: Text('No results match filters'));
                  }

                  return GridView.builder(
                    padding: const EdgeInsets.only(bottom: 8),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      childAspectRatio: .9,
                    ),
                    itemCount: pets.length,
                    itemBuilder: (_, i) => PetCard(
                      pet: pets[i],
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PetDetailsPage(pet: pets[i]),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
