import 'package:flutter/material.dart';
import 'package:refq_app/views/pages/pet.dart';

const _kNavy    = Color(0xFF0C1B4D);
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
    final url = pet.imageUrl?.trim();
    final hasImage = (url != null && url.isNotEmpty);

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(18),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
          border: Border.all(color: Colors.black12, width: 0.8),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // الصورة
            Flexible(
              fit: FlexFit.tight,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                child: hasImage
                    ? Image.network(
                  url!,
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, __, ___) => _placeholder(),
                  loadingBuilder: (c, w, p) =>
                  p == null ? w : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                )
                    : _placeholder(),
              ),
            ),

            // فاصل
            Container(height: 2, color: kBabyBlue),

            // النصوص + chips
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // الاسم
                  Text(
                    pet.name,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: _kNavy,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // chips: النوع + العمر
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _InfoChip(text: _titleCase(pet.species)),
                      _InfoChip(text: _prettyAge(pet.age)), // age: double
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// تنسيق العمر:
  /// < 1 شهر  => أيام (0.5 => 15 d)
  /// >= 1 شهر => yr/mo
  static String _prettyAge(double months) {
    if (months.isNaN || months.isInfinite) return '-';

    // أقل من شهر: أيام (تقريب 30 يوم = شهر)
    if (months < 1) {
      final clamped = months < 0 ? 0.0 : months;
      final days = (clamped * 30).round();
      return '$days d';
    }

    // شهر فأكثر
    final intMonths = months.floor();
    final y = intMonths ~/ 12;
    final m = intMonths % 12;

    if (y > 0 && m == 0) return '$y yr';
    if (y > 0 && m > 0)  return '$y yr $m mo';
    return '$m mo';
  }

  static String _titleCase(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1).toLowerCase();
  }

  Widget _placeholder() {
    return Container(
      color: Colors.white,
      alignment: Alignment.center,
      child: const Icon(Icons.pets, size: 40, color: _kNavy),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String text;
  const _InfoChip({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: kBabyBlue,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _kNavy.withAlpha(38), width: 1.2),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: _kNavy,
          height: 1.2,
        ),
      ),
    );
  }
}
