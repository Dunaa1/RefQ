import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:refq_app/data/notifications_helper.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdoptionRequestDetailsPage extends StatefulWidget {
  final String adoptionId;

  const AdoptionRequestDetailsPage({super.key, required this.adoptionId});

  @override
  State<AdoptionRequestDetailsPage> createState() =>
      _AdoptionRequestDetailsPageState();
}

class _AdoptionRequestDetailsPageState extends State<AdoptionRequestDetailsPage> {
  DocumentSnapshot? adoptionDoc;
  Map<String, dynamic>? userData;
  bool isLoading = true;
  bool isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadAdoption();
  }

  Future<void> _loadAdoption() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('Adoption_Service')
          .doc(widget.adoptionId)
          .get();

      if (!doc.exists) {
        setState(() => isLoading = false);
        return;
      }

      final userId = doc['requesterId'];
      final userSnapshot =
      await FirebaseFirestore.instance.collection('users').doc(userId).get();

      setState(() {
        adoptionDoc = doc;
        userData = userSnapshot.data();
        isLoading = false;
      });
    } catch (e) {
      print('Error loading adoption: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> _updateStatus(String status) async {
    if (isSubmitting) return;
    setState(() => isSubmitting = true);

    try {
      final adoptionRef = FirebaseFirestore.instance
          .collection('Adoption_Service')
          .doc(widget.adoptionId);

      // ✅ تحديث حالة الطلب
      await adoptionRef.update({'request_status': status});

      final adoptionSnapshot = await adoptionRef.get();
      final adoptionData = adoptionSnapshot.data() as Map<String, dynamic>?;
      final userId = adoptionData?['requesterId'];
      final ownerName = adoptionData?['ownerName'] ?? 'The owner';

      if (userId == null) return;

      // ✅ إنشاء إشعار داخلي
      await FirebaseFirestore.instance.collection('notifications').add({
        'receiverId': userId,
        'senderId': FirebaseAuth.instance.currentUser?.uid, // الشخص اللي أرسل الإشعار
        'title': status == 'accepted'
            ? 'Adoption Request Accepted'
            : 'Adoption Request Rejected',
        'body': status == 'accepted'
            ? '$ownerName has accepted your adoption request.'
            : '$ownerName has rejected your adoption request.',
        'relatedAdoptionId': widget.adoptionId,
        'type': 'adoption_status_update',
        'isRead': false,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // ✅ إشعار FCM
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();
      final userToken = userDoc.data()?['fcmToken'];

      if (userToken != null) {
        await sendPushNotification(
          userToken,
          title: status == 'accepted'
              ? 'Adoption Request Accepted'
              : 'Adoption Request Rejected',
          body: status == 'accepted'
              ? '$ownerName has accepted your adoption request.'
              : '$ownerName has rejected your adoption request.',
          bookingId: widget.adoptionId,
        );
      }

      await _loadAdoption();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == 'accepted'
                  ? 'Request accepted successfully!'
                  : 'Request rejected successfully!',
            ),
            backgroundColor:
            status == 'accepted' ? Colors.green : Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Error updating adoption status: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update: $e')),
        );
      }
    } finally {
      setState(() => isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (adoptionDoc == null || !adoptionDoc!.exists) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            Container(
              height: MediaQuery.of(context).padding.top + 80,
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF64ADEF),
                    Color(0xFFC2EBFF),
                    Color(0xFF64ADEF),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(25),
                  bottomRight: Radius.circular(25),
                ),
              ),
              child: SafeArea(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Text(
                      'Adoption Request Details',
                      style: TextStyle(
                        color: Color(0xFF0C1B4D),
                        fontWeight: FontWeight.bold,
                        fontSize: 22,
                      ),
                    ),
                    Positioned(
                      left: 10,
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back,
                            color: Color(0xFF0C1B4D), size: 26),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            const Icon(Icons.info_outline, color: Colors.grey, size: 60),
            const SizedBox(height: 18),
            const Text(
              'This adoption request does not exist or has been removed.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                color: Color(0xFF0C1B4D),
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
          ],
        ),
      );
    }

    final data = adoptionDoc!.data() as Map<String, dynamic>;
    final status = data['request_status'] ?? 'pending';
    final petName = data['petName'] ?? 'Unknown Pet';
    final petType = data['petType'] ?? 'Unknown Type';
    final requesterName = userData?['name'] ?? 'Unknown User';

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Container(
            height: MediaQuery.of(context).padding.top + 80,
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF64ADEF),
                  Color(0xFFC2EBFF),
                  Color(0xFF64ADEF),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(25),
                bottomRight: Radius.circular(25),
              ),
            ),
            child: SafeArea(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Text(
                    'Adoption Request Details',
                    style: TextStyle(
                      color: Color(0xFF0C1B4D),
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                    ),
                  ),
                  Positioned(
                    left: 10,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back,
                          color: Color(0xFF0C1B4D), size: 26),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 50),
          Expanded(
            child: SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    elevation: 6,
                    color: Colors.white,
                    shadowColor: Colors.blue.withOpacity(0.25),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 25),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.person,
                                  color: Color(0xFF0C1B4D), size: 24),
                              const SizedBox(width: 8),
                              Text(
                                requesterName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0C1B4D),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              const Icon(Icons.pets,
                                  color: Color(0xFF0C1B4D), size: 22),
                              const SizedBox(width: 8),
                              Text(
                                '$petName ($petType)',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF0C1B4D),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          if (status == 'pending')
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () => _updateStatus('rejected'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red.shade400,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                    ),
                                    child: const Text(
                                      'Reject',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () => _updateStatus('accepted'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green.shade600,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                    ),
                                    child: const Text(
                                      'Accept',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          else
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: status == 'accepted'
                                    ? Colors.green.withOpacity(0.1)
                                    : Colors.red.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'This request was $status.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: status == 'accepted'
                                      ? Colors.green[700]
                                      : Colors.red[700],
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
