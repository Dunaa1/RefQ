import 'package:flutter/material.dart';
import 'package:refq_app/models/pet.dart';

class PetDetailsPage extends StatelessWidget {
  final Pet pet;
  const PetDetailsPage({super.key, required this.pet});

  @override
  Widget build(BuildContext context) {
    final ageLabel = _formatAgePretty(pet.age);
    return Scaffold(
      backgroundColor: const Color(0xFFDAF0FF),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: 12, left: 12,
              child: _roundIconButton(context, icon: Icons.arrow_back, onTap: () => Navigator.pop(context)),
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
                      Text(pet.name,
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF0C1B4D))),
                      const SizedBox(height: 4),
                      Text('Age: $ageLabel', style: const TextStyle(fontSize: 18, color: Colors.black87)),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 12, runSpacing: 12,
                        children: [
                          _chipKV('Sex', pet.gender),
                          _chipKV('Weight', '${pet.weight}kg'),
                          _chipKV('Species', pet.species),
                          _chipKV('Breed', pet.breed.isEmpty ? '—' : pet.breed),
                        ],
                      ),
                      const SizedBox(height: 18),
                      if (pet.medicalInfo.isNotEmpty) ...[
                        Text(pet.medicalInfo, style: const TextStyle(fontSize: 15, height: 1.4)),
                        const SizedBox(height: 18),
                      ],
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {/* TODO: منطق بدء طلب التبنّي */},
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            backgroundColor: const Color(0xFF4BA3FF),
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Adopt Me', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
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

  static Widget _bubble(double size) => Container(
    width: size, height: size,
    decoration: BoxDecoration(color: Colors.white.withOpacity(0.25), shape: BoxShape.circle),
  );

  static Widget _roundIconButton(BuildContext context, {required IconData icon, required VoidCallback onTap}) {
    return Material(
      color: Colors.white, borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12), onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(8.0), child: Icon(icon, color: const Color(0xFF0C1B4D))),
      ),
    );
  }

  static Widget _chipKV(String k, String v) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: const Color(0xFFE1F2FF), borderRadius: BorderRadius.circular(18)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text('$k: ', style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF0C1B4D))),
        Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
      ]),
    );
  }

  static String _formatAgePretty(int months) {
    final y = months ~/ 12, m = months % 12;
    if (y > 0 && m == 0) return '$y';
    if (y > 0 && m > 0) return '$y yr $m mo';
    return '$m mo';
  }
}
