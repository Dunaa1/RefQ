import 'package:flutter/material.dart';
import 'package:refq_app/views/pages/pet.dart';

const kLightBlue = Color(0xFFC2EBFF);
const kBlue      = Color(0xFF64ADEF);
const kNavy      = Color(0xFF0C1B4D);

class PetDetailsPage extends StatelessWidget {
  final Pet pet;
  const PetDetailsPage({super.key, required this.pet});

  @override
  Widget build(BuildContext context) {
    final ageLabel   = _formatAgePretty(pet.age);
    final gender     = _orDash(pet.gender);
    final species    = _orDash(pet.species);
    final breed      = _orDash(pet.breed);
    final weightText = _numOrDash(pet.weight, suffix: 'kg'); // يدعم null

    return Scaffold(
      backgroundColor: kLightBlue,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            final shortestSide = c.biggest.shortestSide;
            final double photoSize = (shortestSide * 0.68).clamp(280.0, 460.0);
            final double sheetTop  = c.maxHeight * 0.60;

            return Stack(
              children: [
                // ⬅️ Back Arrow
                Positioned(
                  top: 12,
                  left: 4,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: kNavy),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),

                // صورة الحيوان
                Align(
                  alignment: const Alignment(0, -0.62),
                  child: _PetPhotoBox(
                    size: photoSize,
                    imageUrl: (pet.imageUrl ?? '').trim().isEmpty ? null : pet.imageUrl,
                    alignment: Alignment.topCenter,
                  ),
                ),

                // الشيت
                Positioned.fill(
                  top: sheetTop,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                    ),
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          pet.name,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: kNavy,
                          ),
                        ),
                        const SizedBox(height: 18),

                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            _InfoPill(title: 'Age',     value: ageLabel),
                            _InfoPill(title: 'Gender',  value: gender),
                            _InfoPill(title: 'Weight',  value: weightText),
                            _InfoPill(title: 'Species', value: species),
                            _InfoPill(title: 'Breed',   value: breed),
                          ],
                        ),

                        const SizedBox(height: 22),

                        // وصف/معلومة طبية
                        if (_notEmpty(pet.medicalInfo))
                          Expanded(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.only(bottom: 90),
                              child: Text(
                                pet.medicalInfo,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 16, height: 1.5),
                              ),
                            ),
                          )
                        else
                          const Spacer(),
                      ],
                    ),
                  ),
                ),

                // زر Adopt Me
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 12 + MediaQuery.of(context).padding.bottom,
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        // TODO: adoption logic
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                        elevation: 2,
                      ),
                      child: const Text('Adopt Me'),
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

  // ---------- Helpers ----------
  static String _formatAgePretty(int months) {
    final y = months ~/ 12, m = months % 12;
    if (y > 0 && m == 0) return '$y yr';
    if (y > 0 && m > 0) return '$y yr $m mo';
    return '$m mo';
  }

  static bool _notEmpty(String? s) => s != null && s.trim().isNotEmpty;

  /// يعيد "-" إذا كانت القيمة null أو فاضية
  static String _orDash(String? v) {
    if (v == null) return '-';
    final t = v.trim();
    return t.isEmpty ? '--' : t;
  }

  /// يعيد "-" لو الرقم null، وإلا يعيده مع لاحقة (مثل kg)
  static String _numOrDash(num? v, {String? suffix}) {
    if (v == null) return '-';
    final s = suffix == null ? '$v' : '$v$suffix';
    return s;
  }
}

// شريحة معلومات
class _InfoPill extends StatelessWidget {
  final String title;
  final String value;
  const _InfoPill({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: kLightBlue,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center, // ✅ المحاذاة للسنتر
        children: [
          Text(
            title,
            textAlign: TextAlign.center, // ✅ سنتر
            style: const TextStyle(
              color: kBlue,
              fontWeight: FontWeight.w700,
              fontSize: 12,
              letterSpacing: .2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            textAlign: TextAlign.center, // ✅ سنتر
            style: const TextStyle(
              color: kNavy,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}

class _PetPhotoBox extends StatelessWidget {
  final double size;
  final String? imageUrl;
  final Alignment alignment;
  const _PetPhotoBox({
    required this.size,
    this.imageUrl,
    this.alignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    final border = BorderRadius.circular(36);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: border,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(color: Colors.black12, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: _buildImage(),
    );
  }

  Widget _buildImage() {
    final url = imageUrl?.trim();
    if (url == null || url.isEmpty) return _placeholder();

    return Image.network(
      url,
      fit: BoxFit.cover,
      alignment: alignment,
      filterQuality: FilterQuality.high,
      loadingBuilder: (c, w, p) =>
      p == null ? w : const Center(child: CircularProgressIndicator()),
      errorBuilder: (c, e, s) => _placeholder(),
    );
  }

  Widget _placeholder() {
    return Container(
      color: kLightBlue,
      alignment: Alignment.center,
      child: const Icon(Icons.pets, color: kBlue, size: 110),
    );
  }
}
