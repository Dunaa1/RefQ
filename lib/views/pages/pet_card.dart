import 'package:flutter/material.dart';
import 'package:refq_app/models/pet.dart';

const _kNavy = Color(0xFF0C1B4D); // للنص والأيقونة

class PetCard extends StatelessWidget {
  final Pet pet;
  final Color bgColor;            // ← لون الخلفية القادم من الصفحة
  final VoidCallback? onTap;

  const PetCard({
    super.key,
    required this.pet,
    required this.bgColor,        // ← اجعله مطلوب
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,                                 // ← استخدم اللون
          borderRadius: BorderRadius.circular(24),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Align(
              alignment: Alignment.topRight,
              child: Icon(Icons.pets, size: 22, color: _kNavy), // أيقونة داكنة
            ),
            const Spacer(),
            Text(
              pet.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 18,
                color: _kNavy, // نص داكن فوق الباستيل
              ),
            ),
          ],
        ),
      ),
    );
  }
}
