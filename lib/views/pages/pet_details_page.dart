import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:refq_app/views/pages/pet.dart';
import 'package:refq_app/views/pages/chat_page.dart';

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
    final weightText = _numOrDash(pet.weight, suffix: 'kg');
    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
    final isOwner = currentUserId == pet.ownerId;

    return Scaffold(
      backgroundColor: kLightBlue,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            final shortestSide   = c.biggest.shortestSide;
            final double photoSize = (shortestSide * 0.68).clamp(260.0, 460.0);

            return Stack(
              children: [
                // زر الرجوع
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

                // الشيت قابل للسحب والتمرير
                DraggableScrollableSheet(
                  initialChildSize: 0.46,
                  minChildSize: 0.42,
                  maxChildSize: 0.9,
                  builder: (context, scrollController) {
                    return Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                      ),
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                      child: SingleChildScrollView(
                        controller: scrollController,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Handle
                            Container(
                              width: 42,
                              height: 4,
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: BoxDecoration(
                                color: Colors.black12,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),

                            // الاسم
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

                            // الحبات (سنتر)
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _InfoPill(title: 'Age',     value: ageLabel),
                                _InfoPill(title: 'Gender',  value: gender),
                                _InfoPill(title: 'Weight',  value: weightText),
                                _InfoPill(title: 'Species', value: species),
                                _InfoPill(title: 'Breed',   value: breed),
                              ],
                            ),

                            const SizedBox(height: 18),

                            // عنوان اختياري
                            if (_notEmpty(pet.medicalInfo))
                              const Text(
                                'Medical Info',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: kNavy,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),

                            if (_notEmpty(pet.medicalInfo))
                              const SizedBox(height: 8),

                            // النص الطبي — يلتف ويتمدّد مع التمرير
                            Text(
                              _notEmpty(pet.medicalInfo) ? pet.medicalInfo : '-',
                              textAlign: TextAlign.center,
                              softWrap: true,
                              style: const TextStyle(
                                fontSize: 16,
                                height: 1.5,
                                color: kNavy,
                              ),
                            ),

                            // مسافة أمان عشان ما يتغطّى النص بالأزرار
                            const SizedBox(height: 110),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                // الأزرار ثابتة أسفل
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 12 + MediaQuery.of(context).padding.bottom,
                  child: isOwner
                      ? _buildOwnerButton(context)
                      : _buildVisitorButtons(context, currentUserId),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // زر للمالك (فقط Adopt Me)
  Widget _buildOwnerButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('This is your pet'),
              duration: Duration(seconds: 2),
            ),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.grey,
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
        child: const Text('Your Pet'),
      ),
    );
  }

  // أزرار للزائر (Chat + Adopt)
  Widget _buildVisitorButtons(BuildContext context, String currentUserId) {
    return Row(
      children: [
        // زر Chat
        Expanded(
          flex: 1,
          child: OutlinedButton.icon(
            onPressed: () async {
              if (currentUserId.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please log in to chat'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              if (pet.ownerId.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Owner information not available'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              try {
                // Get owner information
                final ownerDoc = await FirebaseFirestore.instance
                    .collection('users')
                    .doc(pet.ownerId)
                    .get();

                if (!ownerDoc.exists) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Owner not found'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                  return;
                }

                final ownerData = ownerDoc.data() as Map<String, dynamic>;
                final ownerName = ownerData['name'] ?? 'Pet Owner';
                final ownerImage = ownerData['imageUrl'] ??
                    ownerData['profile_photo'] ??
                    ownerData['profileImage'] ?? '';

                if (context.mounted) {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChatPage(
                        currentUserId: currentUserId,
                        otherUserId: pet.ownerId,
                        otherUserName: ownerName,
                        otherUserImage: ownerImage,
                      ),
                    ),
                  );
                }
              } catch (e) {
                print('Error opening chat: $e');
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error opening chat: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            icon: const Icon(Icons.chat_bubble_outline, size: 20),
            label: const Text(
              'Chat',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: kNavy,
              side: const BorderSide(color: kNavy, width: 2),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        // زر Adopt Me
        Expanded(
          flex: 2,
          child: ElevatedButton(
            onPressed: () {
              // TODO: adoption logic
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Adoption feature coming soon!'),
                  duration: Duration(seconds: 2),
                ),
              );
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
      ],
    );
  }

  // ---------- Helpers ----------
  static String _formatAgePretty(num monthsRaw) {
    if (monthsRaw.isNaN || monthsRaw.isInfinite) return '-';

    if (monthsRaw > 0 && monthsRaw < 1) {
      final days = (monthsRaw * 30).round();
      return '$days d';
    }

    final intMonths = monthsRaw.floor();
    final y = intMonths ~/ 12;
    final m = intMonths % 12;

    if (y > 0 && m == 0) return '$y yr';
    if (y > 0 && m > 0)  return '$y yr $m mo';
    return '$m mo';
  }

  static bool _notEmpty(String? s) => s != null && s.trim().isNotEmpty;

  static String _orDash(String? v) {
    if (v == null) return '-';
    final t = v.trim();
    return t.isEmpty ? '-' : t;
  }

  static String _numOrDash(num? v, {String? suffix}) {
    if (v == null || v == 0) return '-';
    return suffix == null ? '$v' : '$v$suffix';
  }
}

// ---------- Info Pill ----------
class _InfoPill extends StatelessWidget {
  final String title;
  final String value;
  const _InfoPill({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    final maxPillWidth = MediaQuery.of(context).size.width * 0.42;

    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: 88,
        maxWidth: maxPillWidth.clamp(120.0, 220.0),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: kLightBlue,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              softWrap: true,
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
              textAlign: TextAlign.center,
              softWrap: true,
              maxLines: 5,
              overflow: TextOverflow.visible,
              style: const TextStyle(
                color: kNavy,
                fontWeight: FontWeight.w800,
                fontSize: 16,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Photo Box ----------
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