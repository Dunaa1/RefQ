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
            // الصورة: تاخذ كل المساحة المتبقية من الكارد
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(0),
                child: hasImage
                    ? Image.network(
                  url!,
                  fit: BoxFit.cover,             // يملأ بالكامل (مربّع تقريبًا حسب مساحة الخلية)
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, __, ___) => _placeholder(),
                  loadingBuilder: (c, w, p) =>
                  p == null ? w : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                )
                    : _placeholder(),
              ),
            ),

            // الفوتر: ارتفاع ثابت وصغير لمنع أي overflow
// كان height: 58
            // كان height: 58
            Container(
              height: 54,                                // ↓ تقلص 4px
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 6), // ↓ قللنا البادينغ
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      pet.name,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,                    // ↓ 13 بدل 14
                        color: _kNavy,
                        height: 1.1,                     // ↓ يقلّل الارتفاع الخطي
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),             // ↓ بدل 4
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _Chip(text: pet.gender),
                        const SizedBox(width: 6),
                        _Chip(text: pet.species),
                      ],
                    ),
                  ),
                ],
              ),
            )

          ],
        ),
      ),
    );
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
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3), // ↓
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _kNavy.withOpacity(.15), width: 1),
      ),
      child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 10,              // ↓
            fontWeight: FontWeight.w700,
            color: _kNavy,
            height: 1.0,
          ),
      ),
    );
  }
}
