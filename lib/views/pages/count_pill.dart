// count_pill.dart
import 'package:flutter/material.dart';

const kBabyBlue = Color(0xFFC2EBFF);
const kNavy     = Color(0xFF0C1B4D);

class CountPill extends StatelessWidget {
  final int count;
  const CountPill({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: kBabyBlue,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.pets, size: 18, color: kNavy),
          const SizedBox(width: 6),
          Text(
            '$count',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: kNavy,
            ),
          ),
        ],
      ),
    );
  }
}
