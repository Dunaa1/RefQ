import 'package:flutter/material.dart';

// ألوان الهوية
const kBabyBlue = Color(0xFFC2EBFF);
const kNavy     = Color(0xFF0C1B4D);

class CountPill extends StatelessWidget {
  final Stream<int> countStream;
  const CountPill({super.key, required this.countStream});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: countStream,
      builder: (_, snap) {
        final count = snap.data ?? 0;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: kBabyBlue,                          // خلفية baby blue
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.pets, size: 18, color: kNavy), // أيقونة بنفس لون النص
              const SizedBox(width: 6),
              Text(
                '$count',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: kNavy,                         // نص كحلي
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
