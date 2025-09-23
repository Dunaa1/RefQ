import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:refq_app/models/pet.dart';
import 'package:refq_app/views/pages/add_pet_button.dart';
import 'package:refq_app/views/pages/filter_sheet.dart';
import 'package:refq_app/views/pages/pet_details_page.dart';
import 'package:refq_app/views/pages/count_pill.dart';
import 'package:refq_app/views/pages/pet_card.dart';

// لوحة الألوان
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

  // مصدر البيانات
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
    // بالِت لتلوين البطاقات بالتتابع
    const palette = [kPurple, kOrange, kBabyBlue, kGreen];

    return Scaffold(
      backgroundColor: Colors.white, // الخلفية المطلوبة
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

            // شريط الفلتر + العدّاد
            Row(
              children: [
                // كبسولة الفلتر: خلفية baby blue ونص/أيقونة green
                // كبسولة الفلتر
                GestureDetector(
                  onTap: _openFilterSheet,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: kBabyBlue,                         // الخلفية: baby blue
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.filter_list, size: 18, color: kNavy), // الأيقونة: نفس لون النصوص
                        const SizedBox(width: 6),
                        Text(
                          _isFiltering ? _currentFiltersLabel : 'Filter pet…',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: kNavy,                        // ← هنا تغيّر اللون
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const Spacer(),

                // عدّاد النتائج بنفس ألوان الفلتر
                CountPill(
                  countStream: _petsStream.map((all) => _applyFilters(all).length),
                  // لو ويدجت CountPill عندك لا يقبل تخصيص ألوان،
                  // إمّا عدّله ليأخذ bg/fg أو استخدم كبسولة مخصّصة هنا:
                  // child: _Pill(count: ...),
                ),
              ],
            ),

            const SizedBox(height: 12),
            const Text(
              'Adopt Pet',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: kNavy, // عنوان داكن
              ),
            ),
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

                  // تجميع الأنواع المتاحة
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
                    itemBuilder: (_, i) {
                      final bg = palette[i % palette.length]; // تتابع الألوان
                      return PetCard(
                        pet: pets[i],
                        bgColor: bg, // ← مرر اللون للبطاقة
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
    );
  }
}
