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

  // map species -> asset (English only)
  String? _assetForSpecies(String raw) {
    final s = raw.trim().toLowerCase();
    if (s.contains('cat'))    return 'assets/images/cat.png';
    if (s.contains('dog'))    return 'assets/images/dog.png';
    if (s.contains('turtle')) return 'assets/images/turtle.png'; // تصحيح
    if (s.contains('fish'))   return 'assets/images/fish.png';
    if (s.contains('bird'))   return 'assets/images/bird.png';
    if (s.contains('rabbit')) return 'assets/images/rabbit.png';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final iconPath = _assetForSpecies(pet.species);

    return InkWell(
      borderRadius: BorderRadius.circular(28),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(28),
        ),
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, c) {
            final shortest = c.biggest.shortestSide;
            final iconSize = shortest * 0.92; // حجم كبير مثل التصميم

            return Stack(
              clipBehavior: Clip.none,
              children: [
                // الاسم: أعلى يسار
                Positioned(
                  left: 8,
                  top: 8,
                  child: Text(
                    pet.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: _kNavy,
                    ),
                  ),
                ),

                // الأيقونة: أسفل يمين، كبيرة وبدون ميلان
                if (iconPath != null)
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: SizedBox(
                      width: iconSize,
                      height: iconSize,
                      child: Image.asset(
                        iconPath,
                        fit: BoxFit.contain,
                        alignment: Alignment.bottomRight,
                        filterQuality: FilterQuality.high,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
