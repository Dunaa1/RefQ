import 'package:flutter/material.dart';
import 'package:refq_app/models/pet.dart';

const kLightBlue = Color(0xFFC2EBFF); // الخلفية الفاتحة (plain)
const kBlue      = Color(0xFF64ADEF); // الأزرق الغامق
const kNavy      = Color(0xFF0C1B4D);

class PetDetailsPage extends StatelessWidget {
  final Pet pet;
  const PetDetailsPage({super.key, required this.pet});

  @override
  Widget build(BuildContext context) {
    final ageLabel = _formatAgePretty(pet.age);

    return Scaffold(
      backgroundColor: kLightBlue, // خلفية سادة
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            // نزّل اللوح الأبيض شوي عشان الصورة تبان فوق
            final shortestSide = c.biggest.shortestSide;
// صندوق كبير وواضح
            final double photoSize = (shortestSide * 0.68).clamp(280.0, 460.0);
// نزّل اللوح الأبيض شوي لأن الصورة كبرت
            final double sheetTop  = c.maxHeight * 0.60;


            return Stack(
              children: [
                // زر رجوع
                Positioned(
                  top: 12,
                  left: 12,
                  child: _roundIconButton(
                    context,
                    icon: Icons.arrow_back,
                    onTap: () => Navigator.pop(context),
                  ),
                ),

                // صندوق صورة الحيوان — بالنص فوق
                Align(
                  alignment: const Alignment(0, -0.62),
                  child: _PetPhotoBox(
                    size: photoSize,
                    imageUrl: (pet.imageUrl ?? '').trim().isEmpty ? null : pet.imageUrl,
                    // ركّز الاقتصاص للأعلى قليلًا عشان الوجه يبان أكثر
                    alignment: Alignment.topCenter,
                  ),
                ),


                // اللوح الأبيض (المحتوى)
                Positioned.fill(
                  top: sheetTop,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                    ),
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center, // وسط
                      children: [
                        // الاسم + العمر (سنتر)
                        Text(
                          pet.name,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: kNavy,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Age: $ageLabel',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 18, color: Colors.black87),
                        ),

                        const SizedBox(height: 18),

                        // بوكسات المعلومات — بالوسط ومنزّلة شوي
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            _InfoPill(title: 'Sex',     value: pet.gender),
                            _InfoPill(title: 'Weight',  value: '${pet.weight}kg'),
                            _InfoPill(title: 'Species', value: pet.species),
                            _InfoPill(title: 'Breed',   value: pet.breed.isEmpty ? '—' : pet.breed),
                          ],
                        ),

                        const SizedBox(height: 22),

                        // وصف/معلومة طبية — سنتر
                        if (pet.medicalInfo.isNotEmpty)
                          Expanded(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.only(bottom: 90), // مساحة للزر الثابت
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

                // زر Adopt Me — ثابت أسفل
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
  static Widget _roundIconButton(
      BuildContext context, {
        required IconData icon,
        required VoidCallback onTap,
      }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.all(8.0),
          child: Icon(Icons.arrow_back, color: kNavy),
        ),
      ),
    );
  }

  static String _formatAgePretty(int months) {
    final y = months ~/ 12, m = months % 12;
    if (y > 0 && m == 0) return '$y';
    if (y > 0 && m > 0) return '$y yr $m mo';
    return '$m mo';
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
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

// إطار صورة الحيوان
class _PetPhotoBox extends StatelessWidget {
  final double size;
  final String? imageUrl;
  final Alignment alignment; // جديد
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
    if (imageUrl == null || imageUrl!.trim().isEmpty) return _placeholder();

    return Image.network(
      imageUrl!,
      fit: BoxFit.cover,                 // يملىء البوكس بالكامل
      alignment: alignment,             // ← نتحكم وين يتركز الاقتصاص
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
