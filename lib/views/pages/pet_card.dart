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

  // English-only mapping, icons from assets/images/*.png
  String _assetForSpecies(String raw) {
    final s = raw.trim().toLowerCase();
    if (s.contains('cat'))    return 'assets/images/cat.png';
    //if (s.contains('dog'))    return 'assets/images/dog.png';
    //if (s.contains('fish'))   return 'assets/images/fish.png';
    //if (s.contains('rabbit')) return 'assets/images/rabbit.png';
    //if (s.contains('turtle')) return 'assets/images/turtle.png';
    // default fallback
    return 'assets/images/dog.png';
  }

  @override
  Widget build(BuildContext context) {
    final iconPath = _assetForSpecies(pet.species);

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
              // Try to tint PNG to black; ideally provide black PNGs directly
              child: ColorFiltered(
                colorFilter: const ColorFilter.mode(Colors.black, BlendMode.srcIn),
                child: Image.asset(iconPath, width: 28, height: 28),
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
