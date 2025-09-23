// lib/views/pages/Adoption_page.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:refq_app/models/pet.dart';
import 'package:refq_app/views/pages/add_pet_button.dart'; // عدّل المسار لو مختلف

/// صفحة التبنّي مع فلاتر + عدّاد + Grid + تفاصيل + زر إضافة حيوان.
/// المجموعة: pets (حقل isForAdoption = true)
class AdoptionPage extends StatefulWidget {
  final String userId; // نأخذ userId من الخارج

  const AdoptionPage({super.key, required this.userId});

  @override
  State<AdoptionPage> createState() => _AdoptionPageState();
}

class _AdoptionPageState extends State<AdoptionPage> {
  // فلاتر
  String _nameQuery = '';
  String? _species;
  String? _gender;

  // لتجميع الأنواع المتوفرة ديناميكيًا
  final Set<String> _availableSpecies = {};

  @override
  Widget build(BuildContext context) {
    final petsQuery = FirebaseFirestore.instance
        .collection('pets')
        .where('isForAdoption', isEqualTo: true)
        .limit(100);

    final petsStream = petsQuery.snapshots();

    return Scaffold(
      appBar: AppBar(title: const Text('Adoption Page')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // زر إضافة حيوان (يمرَّر له userId)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AddPetButton(currentUserId: widget.userId),
              ),

              // الصف العلوي: زر الفلتر + شارة العدّاد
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
                  _CountPill(
                    countStream: petsStream.map((snap) {
                      final all = snap.docs
                          .map((d) => Pet.fromMap(d.id, d.data() as Map<String, dynamic>))
                          .toList();
                      return _applyFilters(all).length;
                    }),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              const Center(
                child: Text(
                  'Adopt Pet',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 12),

              // القائمة
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: petsStream,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(child: Text('Error: ${snapshot.error}'));
                    }

                    final docs = snapshot.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return const Center(child: Text('No pets for adoption yet.'));
                    }

                    // بناء كائنات Pet + تحديث أنواع الـ species المتاحة
                    final allPets = docs.map((d) {
                      final data = d.data() as Map<String, dynamic>;
                      final pet = Pet.fromMap(d.id, data);
                      final s = pet.species.trim();
                      if (s.isNotEmpty) _availableSpecies.add(s);
                      return pet;
                    }).toList();

                    // تطبيق الفلاتر
                    final pets = _applyFilters(allPets);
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
                      itemBuilder: (context, i) => _PetCard(pet: pets[i]),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // هل يوجد فلاتر مفعّلة؟
  bool get _isFiltering => _nameQuery.isNotEmpty || _species != null || _gender != null;

  // نص موجز للفلاتر الحالية
  String get _currentFiltersLabel {
    final parts = <String>[];
    if (_nameQuery.isNotEmpty) parts.add('“$_nameQuery”');
    if (_species != null) parts.add(_species!);
    if (_gender != null) parts.add(_gender!);
    return parts.join(' • ');
  }

  // تطبيق الفلاتر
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

  // ورقة الفلاتر
  void _openFilterSheet() {
    final nameController = TextEditingController(text: _nameQuery);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        String? tempSpecies = _species;
        String? tempGender = _gender;

        final speciesOptions = ['All', ..._availableSpecies.toList()..sort()];
        const genderOptions = ['All', 'Male', 'Female', 'Unknown'];

        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
            top: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text('Filter pets',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),

              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Search by name',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: tempSpecies ?? 'All',
                items: speciesOptions
                    .map((s) => DropdownMenuItem<String>(
                  value: s == 'All' ? 'All' : s,
                  child: Text(s),
                ))
                    .toList(),
                onChanged: (v) {
                  tempSpecies = (v == null || v == 'All') ? null : v;
                },
                decoration: const InputDecoration(
                  labelText: 'Species',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: tempGender ?? 'All',
                items: genderOptions
                    .map((g) => DropdownMenuItem<String>(
                  value: g == 'All' ? 'All' : g,
                  child: Text(g),
                ))
                    .toList(),
                onChanged: (v) {
                  tempGender = (v == null || v == 'All') ? null : v;
                },
                decoration: const InputDecoration(
                  labelText: 'Gender',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _nameQuery = '';
                        _species = null;
                        _gender = null;
                      });
                      Navigator.pop(context);
                    },
                    child: const Text('Clear'),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() {
                        _nameQuery = nameController.text.trim();
                        _species = tempSpecies;
                        _gender = tempGender;
                      });
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.check),
                    label: const Text('Apply'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// شارة عدّاد النتائج
class _CountPill extends StatelessWidget {
  final Stream<int> countStream;
  const _CountPill({required this.countStream});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: countStream,
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF6FF),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.pets, size: 18),
              const SizedBox(width: 6),
              Text('$count', style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        );
      },
    );
  }
}

/// كرت عرض
class _PetCard extends StatelessWidget {
  final Pet pet;
  const _PetCard({required this.pet});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => PetDetailsPage(pet: pet)),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFEAF6FF),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Align(alignment: Alignment.topRight, child: Icon(Icons.pets, size: 28)),
            const Spacer(),
            Text(
              pet.name,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class PetDetailsPage extends StatelessWidget {
  final Pet pet;
  const PetDetailsPage({super.key, required this.pet});

  @override
  Widget build(BuildContext context) {
    final ageLabel = _formatAgePretty(pet.age); // العمر بالأشهر من الموديل
    return Scaffold(
      backgroundColor: const Color(0xFFDAF0FF),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: 12,
              left: 12,
              child: _roundIconButton(
                context,
                icon: Icons.arrow_back,
                onTap: () => Navigator.pop(context),
              ),
            ),
            Positioned(right: -10, top: 60, child: _bubble(90)),
            Positioned(right: 40, top: 110, child: _bubble(50)),
            Positioned(left: -20, top: 140, child: _bubble(70)),
            Positioned(left: 40, top: 200, child: _bubble(40)),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pet.name,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0C1B4D),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('Age: $ageLabel',
                          style: const TextStyle(fontSize: 18, color: Colors.black87)),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _chipKV('Sex', pet.gender),
                          _chipKV('Weight', '${pet.weight}kg'),
                          _chipKV('Species', pet.species),
                          _chipKV('Breed', pet.breed.isEmpty ? '—' : pet.breed),
                        ],
                      ),
                      const SizedBox(height: 18),
                      if (pet.medicalInfo.isNotEmpty) ...[
                        Text(
                          pet.medicalInfo,
                          style: const TextStyle(fontSize: 15, height: 1.4),
                        ),
                        const SizedBox(height: 18),
                      ],
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            // TODO: منطق بدء طلب التبنّي
                          },
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            backgroundColor: const Color(0xFF4BA3FF),
                            foregroundColor: Colors.white,
                          ),
                          child: const Text(
                            'Adopt Me',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- helpers UI ----------
  static Widget _bubble(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.25),
        shape: BoxShape.circle,
      ),
    );
  }

  static Widget _roundIconButton(BuildContext context,
      {required IconData icon, required VoidCallback onTap}) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Icon(icon, color: const Color(0xFF0C1B4D)),
        ),
      ),
    );
  }

  static Widget _chipKV(String k, String v) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFE1F2FF),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$k: ',
              style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF0C1B4D))),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  static String _formatAgePretty(int months) {
    final y = months ~/ 12;
    final m = months % 12;
    if (y > 0 && m == 0) return '$y';
    if (y > 0 && m > 0) return '$y yr $m mo';
    return '$m mo';
  }
}
