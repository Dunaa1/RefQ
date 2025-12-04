import 'package:flutter/material.dart';
import 'package:refq_app/views/pages/pet.dart';

const _kNavy = Color(0xFF0C1B4D);
const kBabyBlue = Color(0xFFC2EBFF);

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

  @override
  Widget build(BuildContext context) {
    final url = pet.imageUrl.trim();
    final hasImage = url.isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 180,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF64ADEF).withOpacity(0.15),
              blurRadius: 16,
              offset: const Offset(0, 8),
              spreadRadius: -4,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Image Section
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        hasImage
                            ? Image.network(
                          url,
                          fit: BoxFit.cover,
                          filterQuality: FilterQuality.high,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Container(
                              color: const Color(0xFFF5F7FA),
                              child: const Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Color(0xFF64ADEF),
                                  ),
                                ),
                              ),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) {
                            return _placeholder();
                          },
                        )
                            : _placeholder(),
                      ],
                    ),
                  ),

                  // Info Section
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Pet Name
                        Text(
                          pet.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: _kNavy,
                          ),
                        ),
                        const SizedBox(height: 6),

                        // Species and Age Row
                        Row(
                          children: [
                            // Species Chip
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF64ADEF).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _titleCase(pet.species),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64ADEF),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            // Age Chip
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF8E1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _prettyAge(pet.age),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFFFFB800),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),


            ],
          ),
        ),
      ),
    );
  }

  /// Format age:
  /// < 1 month => days (0.5 => 15 d)
  /// >= 1 month => yr/mo
  static String _prettyAge(double months) {
    if (months.isNaN || months.isInfinite) return '-';

    // Less than 1 month: show days (approximation: 30 days = 1 month)
    if (months < 1) {
      final clamped = months < 0 ? 0.0 : months;
      final days = (clamped * 30).round();
      return '$days d';
    }

    // 1 month or more
    final intMonths = months.floor();
    final y = intMonths ~/ 12;
    final m = intMonths % 12;

    if (y > 0 && m == 0) return '$y yr';
    if (y > 0 && m > 0) return '$y yr $m mo';
    return '$m mo';
  }

  static String _titleCase(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1).toLowerCase();
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFFF5F7FA),
      alignment: Alignment.center,
      child: const Icon(
        Icons.pets_rounded,
        size: 40,
        color: Color(0xFF64ADEF),
      ),
    );
  }
}