import 'package:flutter/material.dart';
import 'package:refq_app/models/pet.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

const _kNavy = Color(0xFF0C1B4D);

class PetCard extends StatelessWidget {
  final Pet pet;
  final Color bgColor;
  final VoidCallback? onTap;

  const PetCard({
    super.key,
    required this.pet,
    required this.bgColor,
    this.onTap,
  });

  IconData _iconForSpecies(String raw) {
    final s = raw.trim().toLowerCase();
    // دعم أسماء عربية/إنجليزي
    if (s.contains('cat') || s.contains('قط')) return FontAwesomeIcons.cat;
    if (s.contains('dog') || s.contains('كلب')) return FontAwesomeIcons.dog;
    if (s.contains('fish') || s.contains('سمك') || s.contains('سمكة')) return FontAwesomeIcons.fish;
    if (s.contains('rabbit') || s.contains('أرنب')) return FontAwesomeIcons.rabbit;
    if (s.contains('turtle') || s.contains('سلحف')) return FontAwesomeIcons.turtle;
    // افتراضيًا (لو نوع غير مدعوم) نختار كلب كأيقونة عامة
    return FontAwesomeIcons.dog;
  }

  @override
  Widget build(BuildContext context) {
    final icon = _iconForSpecies(pet.species);

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(24),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: FaIcon(
                icon,
                size: 28,
                color: Colors.black87, // ← أسود
              ),
            ),
            const Spacer(),
            Text(
              pet.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 18,
                color: _kNavy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
