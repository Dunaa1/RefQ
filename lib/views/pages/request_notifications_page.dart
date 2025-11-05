import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:refq_app/data/notifications_helper.dart';
import 'chat_page.dart'; // Import your ChatPage

class RequestNotificationsPage extends StatefulWidget {
  const RequestNotificationsPage({super.key});

  @override
  State<RequestNotificationsPage> createState() => _RequestsPageState();
}

class _RequestsPageState extends State<RequestNotificationsPage> {
  bool isLoading = true;
  List<DocumentSnapshot> boardingRequests = [];
  List<DocumentSnapshot> adoptionRequests = [];

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    setState(() => isLoading = true);
    try {
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;

      // Boarding Requests pending
      final boardingSnapshot = await FirebaseFirestore.instance
          .collection('Boarding_Service')
          .where('petSitterId', isEqualTo: currentUserId)
          .where('request_status', isEqualTo: 'pending')
          .get();

      // Adoption Requests pending
      final adoptionSnapshot = await FirebaseFirestore.instance
          .collection('Adoption_Service')
          .where('ownerId', isEqualTo: currentUserId)
          .where('request_status', isEqualTo: 'pending')
          .get();

      setState(() {
        boardingRequests = boardingSnapshot.docs;
        adoptionRequests = adoptionSnapshot.docs;
        isLoading = false;
      });
    } catch (e) {
      print('Error loading requests: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> _sendRequestNotification({
    required String userId,
    required String senderName,
    required String requestId,
    required String status,
    required String type,
  }) async {
    try {
      // Internal notification
      await FirebaseFirestore.instance.collection('notifications').add({
        'receiverId': userId,
        'senderId': FirebaseAuth.instance.currentUser?.uid,
        'title': status == 'accepted' ? 'Request Accepted' : 'Request Rejected',
        'body': status == 'accepted'
            ? (type == 'boarding'
            ? '$senderName has accepted your $type request. You have 24 hours to pay.'
            : '$senderName has accepted your $type request.')
            : '$senderName has rejected your $type request.',
        'relatedRequestId': requestId,
        'type': '${type}_status_update',
        'isRead': false,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // FCM notification
      final userDoc =
      await FirebaseFirestore.instance.collection('users').doc(userId).get();
      if (userDoc.exists && userDoc.data()?['fcmToken'] != null) {
        final userToken = userDoc['fcmToken'];
        await sendPushNotification(
          userToken,
          title: status == 'accepted' ? 'Request Accepted' : 'Request Rejected',
          body: status == 'accepted'
              ? (type == 'boarding'
              ? '$senderName has accepted your $type request. You have 24 hours to pay.'
              : '$senderName has accepted your $type request.')
              : '$senderName has rejected your $type request.',
          bookingId: requestId,
        );
      }
    } catch (e) {
      print('Error sending notification: $e');
    }
  }

  void _updateStatus(DocumentSnapshot doc, String status, bool isBoarding) async {
    try {
      final ref = isBoarding
          ? FirebaseFirestore.instance.collection('Boarding_Service').doc(doc.id)
          : FirebaseFirestore.instance.collection('Adoption_Service').doc(doc.id);

      await ref.update({'request_status': status});
      if (!isBoarding && status == 'accepted') {
        final data = doc.data() as Map<String, dynamic>;
        final petId = data['petId'];

        if (petId != null) {
          // ❌ أولاً: رفض كل الطلبات الثانية على نفس الحيوان
          final otherRequests = await FirebaseFirestore.instance
              .collection('Adoption_Service')
              .where('petId', isEqualTo: petId)
              .where('request_status', isEqualTo: 'pending')
              .get();

          for (var otherDoc in otherRequests.docs) {
            if (otherDoc.id != doc.id) {
              final otherData = otherDoc.data() as Map<String, dynamic>?;

              final otherUserId = otherData?['requesterId'];
              if (otherUserId == null) continue;

              await otherDoc.reference.update({'request_status': 'rejected'});

              setState(() {
                adoptionRequests.removeWhere((r) => r.id == otherDoc.id);
              });

              try {
                final senderDoc = await FirebaseFirestore.instance
                    .collection('users')
                    .doc(FirebaseAuth.instance.currentUser?.uid)
                    .get();
                final senderName = senderDoc.data()?['name'] ?? 'Pet Owner';

                await _sendRequestNotification(
                  userId: otherUserId,
                  senderName: senderName,
                  requestId: otherDoc.id,
                  status: 'rejected',
                  type: 'adoption',
                );

                print("✅ Rejection notification sent to $otherUserId");
              } catch (e) {
                print('⚠️ Error sending rejection notification to other requester: $e');
              }
            }
          }

          // 🐾 بعدها حذف الحيوان من pets
          await FirebaseFirestore.instance
              .collection('pets')
              .doc(petId)
              .delete();
        }
      }


      // Remove from list
      setState(() {
        if (isBoarding) {
          boardingRequests.removeWhere((d) => d.id == doc.id);
        } else {
          adoptionRequests.removeWhere((d) => d.id == doc.id);
        }
      });

      // Get sender name (current user)
      final senderDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(FirebaseAuth.instance.currentUser?.uid)
          .get();
      final senderName = senderDoc.data()?['name'] ?? 'Someone';

      // Send notification to requester
      final data = doc.data() as Map<String, dynamic>;
      final userId = isBoarding ? (data['userId'] ?? '') : (data['requesterId'] ?? '');

      await _sendRequestNotification(
          userId: userId,
          senderName: senderName,
          requestId: doc.id,
          status: status,
          type: isBoarding ? 'boarding' : 'adoption');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(status == 'accepted'
              ? 'Request accepted successfully!'
              : 'Request rejected successfully!'),
          backgroundColor: status == 'accepted' ? Colors.green : Colors.red,
        ),
      );
    } catch (e) {
      print('Error updating status: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to update status.')),
      );
    }
  }

  Future<void> _openChat(
      String otherUserId, String otherUserName, String otherUserImage) async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatPage(
          currentUserId: currentUserId,
          otherUserId: otherUserId,
          otherUserName: otherUserName,
          otherUserImage: otherUserImage,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: Column(
        children: [
          // الهيدر
          Container(
            height: MediaQuery.of(context).padding.top + 80,
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF64ADEF),
                  Color(0xFFC2EBFF),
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
                    'Requests',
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
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  if (boardingRequests.isEmpty && adoptionRequests.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        "You have no requests.",
                        style: TextStyle(fontSize: 16, color: Colors.grey),
                      ),
                    )
                  else ...[
                    if (boardingRequests.isNotEmpty) ...[
                      ...boardingRequests.map((doc) => _buildBoardingCard(doc)).toList(),
                    ],
                    if (adoptionRequests.isNotEmpty) ...[
                      ...adoptionRequests.map((doc) => _buildAdoptionCard(doc)).toList(),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBoardingCard(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final startDate = (data['startDate'] as Timestamp?)?.toDate();
    final endDate = (data['endDate'] as Timestamp?)?.toDate();
    final dateRange = (startDate != null && endDate != null)
        ? "${DateFormat('MMM dd, yyyy').format(startDate)} → ${DateFormat('MMM dd, yyyy').format(endDate)}"
        : "Dates not available";
    final totalPrice = data['totalPrice'] ?? 'NA';
    final pets = List<Map<String, dynamic>>.from(data['petDetails'] ?? []);
    final createdAt =
        (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    final requesterId = data['userId'];

    return FutureBuilder<DocumentSnapshot>(
      future:
      FirebaseFirestore.instance.collection('users').doc(requesterId).get(),
      builder: (context, snapshot) {
        String requesterName = 'Unknown User';
        String requesterImage = '';
        if (snapshot.hasData && snapshot.data!.exists) {
          final userData = snapshot.data!.data() as Map<String, dynamic>?;
          requesterName = userData?['name'] ?? 'Unknown User';
          requesterImage = userData?['profileImageUrl'] ?? '';
        }

        return Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          elevation: 6,
          margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Boarding Request",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0C1B4D),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.person, color: Color(0xFF0C1B4D), size: 24),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        requesterName,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF0C1B4D),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.chat_bubble_outline,
                        color: Color(0xFF0C1B4D),
                        size: 22,
                      ),
                      onPressed: () =>
                          _openChat(requesterId, requesterName, requesterImage),
                      tooltip: 'Chat with requester',
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.calendar_today, color: Color(0xFF0C1B4D)),
                    const SizedBox(width: 6),
                    Text(" $dateRange",
                        style: const TextStyle(color: Color(0xFF0C1B4D))),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.monetization_on, color: Color(0xFF0C1B4D)),
                    const SizedBox(width: 6),
                    Text(" $totalPrice SAR",
                        style: const TextStyle(color: Color(0xFF0C1B4D))),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: const [
                    Icon(Icons.pets, color: Color(0xFF0C1B4D)),
                    SizedBox(width: 6),
                    Text(
                      "Pet",
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0C1B4D)),
                    ),
                  ],
                ),
                ...pets.map((p) => Padding(
                  padding: const EdgeInsets.only(left: 28, top: 2),
                  child: Text("- ${p['petName']} (${p['petType']})",
                      style:
                      const TextStyle(color: Color(0xFF0C1B4D))),
                )),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () => _updateStatus(doc, 'rejected', true),
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.red.shade400,
                        child:
                        const Icon(Icons.close, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () => _updateStatus(doc, 'accepted', true),
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.green.shade600,
                        child:
                        const Icon(Icons.check, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Text(
                    DateFormat('MMM dd, yyyy – hh:mm a').format(createdAt),
                    style: const TextStyle(
                        color: Color(0xFF8E8E93), fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAdoptionCard(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final petName = data['petName'] ?? 'Unknown Pet';
    final requesterId = data['requesterId'];
    final createdAt =
        (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();

    return FutureBuilder<DocumentSnapshot>(
      future:
      FirebaseFirestore.instance.collection('users').doc(requesterId).get(),
      builder: (context, snapshot) {
        String requesterName = 'Unknown User';
        String requesterImage = '';
        if (snapshot.hasData && snapshot.data!.exists) {
          final userData = snapshot.data!.data() as Map<String, dynamic>?;
          requesterName = userData?['name'] ?? 'Unknown User';
          requesterImage = userData?['profileImageUrl'] ?? '';
        }

        return Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          elevation: 6,
          margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Adoption Request",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0C1B4D),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.person, color: Color(0xFF0C1B4D)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(requesterName,
                          style:
                          const TextStyle(color: Color(0xFF0C1B4D))),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.chat_bubble_outline,
                        color: Color(0xFF0C1B4D),
                        size: 22,
                      ),
                      onPressed: () => _openChat(
                          requesterId, requesterName, requesterImage),
                      tooltip: 'Chat with requester',
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.pets, color: Color(0xFF0C1B4D)),
                    const SizedBox(width: 6),
                    Text("$petName",
                        style:
                        const TextStyle(color: Color(0xFF0C1B4D))),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () => _updateStatus(doc, 'rejected', false),
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.red.shade400,
                        child:
                        const Icon(Icons.close, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            title: const Text(
                              "Confirm Adoption",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0C1B4D), // كحلي
                              ),
                            ),
                            content: const Text(
                              "Once you complete this action, the pet will be removed from your profile and all other adoption requests for this pet will be automatically rejected.",
                              style: TextStyle(color: Color(0xFF0C1B4D)), // نص كحلي ناعم
                            ),
                            actionsAlignment: MainAxisAlignment.spaceBetween,
                            actions: [
                              TextButton(
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  backgroundColor: const Color(0xFF0C1B4D), // كحلي
                                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text("Cancel"),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  backgroundColor: const Color(0xFF0C1B4D), // كحلي
                                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text("Continue"),
                              ),
                            ],
                          ),
                        );

                        if (confirm == true) {
                          _updateStatus(doc, 'accepted', false);
                        }
                      },

                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.green.shade600,
                        child:
                        const Icon(Icons.check, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Text(
                    DateFormat('MMM dd, yyyy – hh:mm a').format(createdAt),
                    style: const TextStyle(
                        color: Colors.grey, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
