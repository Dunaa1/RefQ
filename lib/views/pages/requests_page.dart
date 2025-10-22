import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:refq_app/views/pages/custom_bottom_nav_bar.dart';
import 'package:refq_app/views/pages/custom_top_bar.dart';
import 'package:refq_app/data/notifications_helper.dart';
import 'package:firebase_auth/firebase_auth.dart';




class RequestsPage extends StatefulWidget {
  final String currentUserId;

  const RequestsPage({required this.currentUserId, Key? key}) : super(key: key);

  @override
  State<RequestsPage> createState() => _RequestsPageState();
}

class _RequestsPageState extends State<RequestsPage> {
  bool _showSent = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const CustomTopBar(title: 'Requests'),

          // Toggle Bar
          Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF64ADEF),
                  Color(0xFFC2EBFF),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(25),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _showSent = true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _showSent ? Colors.yellow : Colors.transparent,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: const Center(
                        child: Text(
                          'Sent',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0C1B4D),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _showSent = false),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: !_showSent ? Colors.yellow : Colors.transparent,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: const Center(
                        child: Text(
                          'Received',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0C1B4D),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: _showSent ? _buildSentRequests() : _buildReceivedRequests(),
          ),
        ],
      ),
      bottomNavigationBar: CustomBottomNavBar(
        currentUserId: widget.currentUserId,
        currentPage: NavBarPage.requests,
      ),
    );
  }

  Widget _buildSentRequests() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('Boarding_Service')
          .where('userId', isEqualTo: widget.currentUserId)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text(
              'No sent requests',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            return _buildRequestCard(data, isSent: true, docId: doc.id);
          },
        );
      },
    );
  }

  Widget _buildReceivedRequests() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('Boarding_Service')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text(
              'No received requests',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
          );
        }

        final filteredDocs = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return data['petSitterId'] == widget.currentUserId;
        }).toList();

        if (filteredDocs.isEmpty) {
          return const Center(
            child: Text(
              'No received requests',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: filteredDocs.length,
          itemBuilder: (context, index) {
            final doc = filteredDocs[index];
            final data = doc.data() as Map<String, dynamic>;
            return _buildRequestCard(data, isSent: false, docId: doc.id);
          },
        );
      },
    );
  }

  Future<void> _showCancelDialog(String docId) async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Cancel Request',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF0C1B4D),
            ),
          ),
          content: const Text(
            'Are you sure you want to cancel this request? This action cannot be undone.',
            style: TextStyle(fontSize: 16),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'No',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF0C1B4D),
                    Color(0xFF1E3A8A),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ElevatedButton(
                onPressed: () async {
                  Navigator.of(context).pop();

                  final currentUserId = FirebaseAuth.instance.currentUser!.uid;

                  final bookingSnapshot = await FirebaseFirestore.instance
                      .collection('Boarding_Service')
                      .doc(docId)
                      .get();

                  if (!bookingSnapshot.exists) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Booking not found')),
                    );
                    return;
                  }

                  final bookingData = bookingSnapshot.data() as Map<String, dynamic>;
                  final userId = bookingData['userId'];
                  final petSitterId = bookingData['petSitterId'];

                  final isSitter = currentUserId == petSitterId;

                  await _cancelRequest(docId, cancelledBySitter: isSitter);
                },


                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Yes, Cancel',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _cancelRequest(String docId, {required bool cancelledBySitter}) async {
    try {
      final bookingSnapshot = await FirebaseFirestore.instance
          .collection('Boarding_Service')
          .doc(docId)
          .get();

      if (!bookingSnapshot.exists) {
        throw Exception("Booking not found");
      }

      final bookingData = bookingSnapshot.data() as Map<String, dynamic>;
      final petSitterId = bookingData['petSitterId'];
      final userId = bookingData['userId'];

      // حذف الحجز أولاً
      await FirebaseFirestore.instance
          .collection('Boarding_Service')
          .doc(docId)
          .delete();

      String senderName = '';
      String receiverToken = '';

      if (cancelledBySitter) {
        // pet sitter ألغى
        final sitterDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(petSitterId)
            .get();
        senderName = sitterDoc.data()?['name'] ?? 'Pet Sitter';

        final userDocSnap = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .get();

        // التحقق من التوكن قبل الإرسال
        if (userDocSnap.exists &&
            userDocSnap.data()?['fcmToken'] != null &&
            userDocSnap.data()?['fcmToken'] != '') {
          receiverToken = userDocSnap.data()!['fcmToken'];

          // إرسال FCM
          await sendPushNotification(
            receiverToken,
            title: 'Request Cancelled by Pet Sitter',
            body: '$senderName has cancelled your boarding request.',
            bookingId: docId,
          );
          print('FCM sent to user successfully.');
        } else {
          print('No FCM token found for user $userId');
        }

        // إضافة Notification في قاعدة البيانات
        await FirebaseFirestore.instance.collection('notifications').add({
          'receiverId': userId,
          'senderId': petSitterId,
          'title': 'Request Cancelled by Pet Sitter',
          'body': '$senderName has cancelled your boarding request.',
          'type': 'boarding_cancellation_sitter',
          'relatedBookingId': docId,
          'isRead': false,
          'timestamp': FieldValue.serverTimestamp(),
        });

      } else {
        // user ألغى
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .get();
        senderName = userDoc.data()?['name'] ?? 'A user';

        final sitterDocSnap = await FirebaseFirestore.instance
            .collection('users')
            .doc(petSitterId)
            .get();
        if (sitterDocSnap.exists && sitterDocSnap.data()?['fcmToken'] != null) {
          receiverToken = sitterDocSnap.data()!['fcmToken'];
        } else {
          receiverToken = '';
          print('No FCM token found for sitter $petSitterId');
        }

        await FirebaseFirestore.instance.collection('notifications').add({
          'receiverId': petSitterId,
          'senderId': userId,
          'title': 'Request Cancelled',
          'body': '$senderName has cancelled their boarding request.',
          'type': 'boarding_cancellation_user',
          'relatedBookingId': docId,
          'isRead': false,
          'timestamp': FieldValue.serverTimestamp(),
        });
      }

      // إرسال الإشعار الفعلي فقط إذا التوكن موجود
      if (receiverToken.isNotEmpty) {
        await sendPushNotification(
          receiverToken,
          title: 'Request Cancelled',
          body: '$senderName has cancelled the request.',
          bookingId: docId,
        );
        print('FCM sent successfully.');
      } else {
        print('No FCM token found. Notification not sent.');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(cancelledBySitter
                ? 'Request cancelled successfully by pet sitter.'
                : 'Request cancelled successfully.'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('Error cancelling request: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error cancelling request: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }



  Widget _buildRequestCard(Map<String, dynamic> data, {required bool isSent, required String docId}) {
    final petDetails = (data['petDetails'] as List?)?.isNotEmpty == true
        ? data['petDetails'][0]
        : null;

    final petName = petDetails?['petName'] ?? 'Unknown Pet';
    final petType = petDetails?['petType'] ?? 'Unknown';
    final petSitterName = data['petSitterName'] ?? 'Unknown Sitter';
    final userId = data['userId'] ?? '';
    final pricePerDay = petDetails?['pricePerDay'] ?? 0;
    final numberOfDays = data['numberOfDays'] ?? 0;
    final totalPrice = data['totalPrice'] ?? 0;
    final bookingStatus = data['booking_status'] ?? 'pending';
    final requestStatus = data['request_status'] ?? 'pending';

    // Show cancel button for pending or accepted requests
    final bool showCancelButton = requestStatus.toLowerCase() == 'pending' ||
        (requestStatus.toLowerCase() == 'accepted' && bookingStatus.toLowerCase() == 'pending');

    String startDate = 'N/A';
    String endDate = 'N/A';
    try {
      if (data['startDate'] != null) {
        final DateTime date = (data['startDate'] as Timestamp).toDate();
        startDate = '${date.day}/${date.month}/${date.year}';
      }
      if (data['endDate'] != null) {
        final DateTime date = (data['endDate'] as Timestamp).toDate();
        endDate = '${date.day}/${date.month}/${date.year}';
      }
    } catch (e) {
      print('Error formatting dates: $e');
    }

    Color statusColor;
    switch (requestStatus.toLowerCase()) {
      case 'accepted':
        statusColor = Colors.green;
        break;
      case 'rejected':
        statusColor = Colors.red;
        break;
      default:
        statusColor = Colors.orange;
    }

    return FutureBuilder<DocumentSnapshot>(
      future: !isSent && userId.isNotEmpty
          ? FirebaseFirestore.instance.collection('users').doc(userId).get()
          : null,
      builder: (context, userSnapshot) {
        String displayName;

        if (isSent) {
          displayName = 'To: $petSitterName';
        } else {
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            displayName = 'From: ...';
          } else if (userSnapshot.hasData && userSnapshot.data != null && userSnapshot.data!.exists) {
            final userData = userSnapshot.data!.data() as Map<String, dynamic>?;
            final userName = userData?['name'] ?? 'Unknown User';
            displayName = 'From: $userName';
          } else if (userSnapshot.hasError) {
            print('Error fetching user: ${userSnapshot.error}');
            displayName = 'From: Unknown User';
          } else {
            print('User document does not exist for userId: $userId');
            displayName = 'From: Unknown User';
          }
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.15),
                blurRadius: 10,
                offset: const Offset(0, 4),
                spreadRadius: 0,
              ),
            ],
          ),
          child: Column(
            children: [
              // Header with gradient
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF64ADEF).withOpacity(0.8),
                      const Color(0xFFC2EBFF).withOpacity(0.8),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0C1B4D),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(Icons.pets, color: Color(0xFF0C1B4D), size: 16),
                              const SizedBox(width: 4),
                              Text(
                                '$petName ($petType)',
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Color(0xFF0C1B4D),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        requestStatus.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Body content
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _buildInfoRow(
                      icon: Icons.calendar_today,
                      value: '$startDate - $endDate',
                      iconColor: const Color(0xFF64ADEF),
                    ),
                    const SizedBox(height: 8),
                    _buildInfoRow(
                      icon: Icons.access_time,
                      value: '$numberOfDays days',
                      iconColor: const Color(0xFF64ADEF),
                    ),
                    const SizedBox(height: 8),
                    _buildInfoRow(
                      icon: Icons.attach_money,
                      value: 'Total: $totalPrice SAR',
                      iconColor: Colors.green,
                      isHighlight: true,
                    ),

                    // Always show booking status from database
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0C1B4D).withOpacity(0.05),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: const Color(0xFF0C1B4D).withOpacity(0.1),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: const Color(0xFF0C1B4D),
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Booking: ${bookingStatus.toUpperCase()}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF0C1B4D),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Cancel button - aligned to the right
                    if (showCancelButton) ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton.icon(
                          onPressed: () => _showCancelDialog(docId),
                          icon: const Icon(Icons.cancel_outlined, size: 16),
                          label: const Text(
                            'Cancel Request',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String value,
    required Color iconColor,
    bool isHighlight = false,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, color: iconColor, size: 16),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 14,
              color: const Color(0xFF0C1B4D),
              fontWeight: isHighlight ? FontWeight.bold : FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}