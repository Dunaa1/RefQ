import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:refq_app/views/pages/pet.dart';
import 'package:refq_app/data/notifications_helper.dart';
import 'chat_page.dart'; // Import your ChatPage

const kLightBlue = Color(0xFFC2EBFF);
const kBlue = Color(0xFF64ADEF);
const kNavy = Color(0xFF0C1B4D);

class PetDetailsPage extends StatefulWidget {
  final Pet pet;
  const PetDetailsPage({super.key, required this.pet});

  @override
  State<PetDetailsPage> createState() => _PetDetailsPageState();
}

class _PetDetailsPageState extends State<PetDetailsPage> {

  Future<void> _adoptPet(BuildContext context) async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in first')),
      );
      return;
    }

    if (currentUser.uid == widget.pet.ownerId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You cannot adopt your own pet'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      final adoptionRef = await FirebaseFirestore.instance
          .collection('Adoption_Service')
          .add({
        'petId': widget.pet.id,
        'petName': widget.pet.name,
        'ownerId': widget.pet.ownerId,
        'requesterId': currentUser.uid,
        'request_status': 'pending',
        'requestedAt': FieldValue.serverTimestamp(),
      });
      final currentUserDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .get();
      final currentUserName = currentUserDoc.data()?['name'] ?? 'Someone';


      await FirebaseFirestore.instance.collection('notifications').add({
        'receiverId': widget.pet.ownerId,
        'title': 'New Adoption Request',
        'body': '$currentUserName wants to adopt ${widget.pet.name}!',
        'relatedAdoptionId': adoptionRef.id,
        'timestamp': FieldValue.serverTimestamp(),
      });

      final ownerDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.pet.ownerId)
          .get();

      if (ownerDoc.exists && ownerDoc.data()?['fcmToken'] != null) {
        final ownerToken = ownerDoc['fcmToken'];
        await sendPushNotification(
          ownerToken,
          title: 'New Adoption Request',
          body: '$currentUserName wants to adopt ${widget.pet.name}!',
          bookingId: adoptionRef.id,
        );
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Adoption request sent successfully!'),
          backgroundColor: Colors.green,
        ),
      );

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error sending adoption request: $e')),
      );
    }
  }

  Future<void> _openChatWithOwner(BuildContext context) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in first')),
      );
      return;
    }
    if (currentUser.uid == widget.pet.ownerId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You cannot chat with yourself')),
      );
      return;
    }

    try {
      final ownerDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.pet.ownerId)
          .get();

      if (!ownerDoc.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Owner information not found')),
        );
        return;
      }

      final ownerData = ownerDoc.data();
      final ownerName = ownerData?['name'] ?? 'Pet Owner';
      final ownerImage = ownerData?['profileImageUrl'] ?? '';

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatPage(
            currentUserId: currentUser.uid,
            otherUserId: widget.pet.ownerId,
            otherUserName: ownerName,
            otherUserImage: ownerImage,
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error opening chat: $e')),
      );
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> _adoptionStream() {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return const Stream.empty();

    return FirebaseFirestore.instance
        .collection('Adoption_Service')
        .where('petId', isEqualTo: widget.pet.id)
        .where('requesterId', isEqualTo: currentUser.uid)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    final pet = widget.pet;
    final ageLabel = _formatAgePretty(pet.age);
    final gender = _orDash(pet.gender);
    final species = _orDash(pet.species);
    final breed = _orDash(pet.breed);
    final weightText = _numOrDash(pet.weight, suffix: 'kg');

    return Scaffold(
      backgroundColor: kLightBlue,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            final shortestSide = c.biggest.shortestSide;
            final double photoSize = (shortestSide * 0.68).clamp(260.0, 460.0);

            return Stack(
              children: [
                Positioned(
                  top: 12,
                  left: 4,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: kNavy),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                Align(
                  alignment: const Alignment(0, -0.62),
                  child: _PetPhotoBox(
                    size: photoSize,
                    imageUrl: (pet.imageUrl ?? '').trim().isEmpty
                        ? null
                        : pet.imageUrl,
                    alignment: Alignment.topCenter,
                  ),
                ),
                DraggableScrollableSheet(
                  initialChildSize: 0.46,
                  minChildSize: 0.42,
                  maxChildSize: 0.9,
                  builder: (context, scrollController) {
                    return Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius:
                        BorderRadius.vertical(top: Radius.circular(28)),
                      ),
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                      child: SingleChildScrollView(
                        controller: scrollController,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: 42,
                              height: 4,
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: BoxDecoration(
                                color: Colors.black12,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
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
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _InfoPill(title: 'Age', value: ageLabel),
                                _InfoPill(title: 'Gender', value: gender),
                                _InfoPill(title: 'Weight', value: weightText),
                                _InfoPill(title: 'Species', value: species),
                                _InfoPill(title: 'Breed', value: breed),
                              ],
                            ),
                            const SizedBox(height: 18),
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
                            Text(
                              _notEmpty(pet.medicalInfo)
                                  ? pet.medicalInfo
                                  : '-',
                              textAlign: TextAlign.center,
                              softWrap: true,
                              style: const TextStyle(
                                fontSize: 16,
                                height: 1.5,
                                color: kNavy,
                              ),
                            ),
                            const SizedBox(height: 110),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                if (FirebaseAuth.instance.currentUser?.uid != pet.ownerId)
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 12 + MediaQuery.of(context).padding.bottom,
                    child: Row(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: kBlue, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: IconButton(
                            onPressed: () => _openChatWithOwner(context),
                            icon: const Icon(
                              Icons.chat_bubble_outline,
                              color: kBlue,
                              size: 26,
                            ),
                            tooltip: 'Chat with owner',
                            padding: const EdgeInsets.all(12),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                            stream: _adoptionStream(),
                            builder: (context, snapshot) {
                              String buttonText = 'Adopt Me';
                              bool buttonEnabled = true;
                              Color buttonColor = kBlue;

                              if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                                final request = snapshot.data!.docs.first.data();
                                final status = request['request_status'];
                                if (status == 'pending') {
                                  buttonText = 'Request Sent';
                                  buttonEnabled = false;
                                  buttonColor = Colors.orange;
                                } else if (status == 'accepted') {
                                  buttonText = 'Request Accepted';
                                  buttonEnabled = false;
                                  buttonColor = Color(0xFF00C853);                                 } else if (status == 'rejected') {
                                  buttonText = 'Adopt Me';
                                  buttonEnabled = true;
                                  buttonColor = kBlue;
                                }
                              }

                              return ElevatedButton(
                                onPressed: buttonEnabled ? () => _adoptPet(context) : null,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: buttonColor,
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
                                child: Text(buttonText),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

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
    if (y > 0 && m > 0) return '$y yr $m mo';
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
