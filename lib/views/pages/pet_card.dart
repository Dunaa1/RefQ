import 'package:flutter/material.dart';
import 'package:refq_app/models/pet.dart';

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

  /// English-only. رجّع null لو ما عندنا أيقونة لهالنوع
  String? _assetForSpecies(String raw) {
    final s = raw.trim().toLowerCase();
    if (s.contains('cat')) return 'assets/images/cat.png';
    if (s.contains('dog')) return 'assets/images/dog.png';
    if (s.contains('turtl')) return 'assets/images/turtl.png';
    if (s.contains('fish')) return 'assets/images/fish.png';
    if (s.contains('bird')) return 'assets/images/bird.png';
    if (s.contains('rabbit')) return 'assets/images/rabbit.png';

    return null; // الأنواع الثانية حالياً بدون صورة → ما نعرض شي
  }

  @override
  Widget build(BuildContext context) {
    final iconPath = _assetForSpecies(pet.species);

    // داخل build()
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(24),
        ),
        padding: const EdgeInsets.all(14),
        child: Stack(
          clipBehavior: Clip.none, // ← لا تقص الدوران
          children: [
            if (iconPath != null)
              Align(
                alignment: Alignment.bottomRight,
                child: Transform.rotate(
                  angle: 10 * 3.1415926535 / 180, // ← لفّة يمين ~10 درجات
                  alignment: Alignment.bottomRight, // ← محور الدوران
                  child: FractionallySizedBox(
                    widthFactor: 0.90,
                    heightFactor: 0.90,
                    child: Image.asset(
                      iconPath,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                ),
              ),

            Positioned(
              left: 0,
              bottom: 0,
              child: Text(
                pet.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: Color(0xFF0C1B4D),
                ),
              ),
            ),
 
          ],
        ),
      ),
    );

  }
}
