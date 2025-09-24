import 'package:flutter/material.dart';
import 'package:refq_app/models/pet.dart';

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

            Expanded(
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


            Container(height: 2, color: kBabyBlue),


            Container(
              height: 60,
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
              color: Colors.white,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // الاسم
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      pet.name,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: _kNavy,
                        height: 1.1,
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),


                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _Chip(text: pet.species),
                        _Chip(text: _prettyAge(pet.age)),
                        _Chip(text: pet.gender),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _prettyAge(int months) {
    final y = months ~/ 12, m = months % 12;
    if (y > 0 && m == 0) return '$y yr';
    if (y > 0) return '$y yr $m mo';
    return '$m mo';
  }

  Widget _placeholder() {
    return Container(
      color: Colors.white,
      alignment: Alignment.center,
      child: const Icon(Icons.pets, size: 40, color: _kNavy),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  const _Chip({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: kBabyBlue,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _kNavy.withAlpha(38), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,  // ← سنتر أفقي
        crossAxisAlignment: CrossAxisAlignment.center, // ← سنتر عمودي
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(color: kBabyBlue, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            text,
            textAlign: TextAlign.center, // ← سنتر النص نفسه
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: _kNavy,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

