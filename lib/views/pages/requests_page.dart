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
  String _filterType = 'all'; // 'all', 'boarding', 'adoption'

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const CustomTopBar(title: 'Requests'),

          // Toggle Bar for Sent/Received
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

          // Filter Chips for Request Type
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildFilterChip('All', 'all', Icons.grid_view),
                const SizedBox(width: 12),
                _buildFilterChip('Boarding', 'boarding', Icons.home),
                const SizedBox(width: 12),
                _buildFilterChip('Adoption', 'adoption', Icons.favorite),
              ],
            ),
          ),

          const SizedBox(height: 8),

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

  Widget _buildFilterChip(String label, String value, IconData icon) {
    final isSelected = _filterType == value;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _filterType = value;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF0C1B4D) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? const Color(0xFF0C1B4D) : Colors.grey[300]!,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.2),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? Colors.white : const Color(0xFF0C1B4D),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : const Color(0xFF0C1B4D),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSentRequests() {
    return StreamBuilder<List<QuerySnapshot>>(
      stream: _combinedSentStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData) {
          return const Center(
            child: Text(
              'No sent requests',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
          );
        }

        final boardingDocs = snapshot.data![0].docs;
        final adoptionDocs = snapshot.data![1].docs;

        // Combine and sort by createdAt/requestedAt
        final allRequests = <Map<String, dynamic>>[];

        // Add boarding requests if filter allows
        if (_filterType == 'all' || _filterType == 'boarding') {
          for (var doc in boardingDocs) {
            final data = doc.data() as Map<String, dynamic>;
            allRequests.add({
              'type': 'boarding',
              'docId': doc.id,
              'data': data,
              'timestamp': data['createdAt'],
            });
          }
        }

        // Add adoption requests if filter allows
        if (_filterType == 'all' || _filterType == 'adoption') {
          for (var doc in adoptionDocs) {
            final data = doc.data() as Map<String, dynamic>;
            allRequests.add({
              'type': 'adoption',
              'docId': doc.id,
              'data': data,
              'timestamp': data['requestedAt'],
            });
          }
        }

        if (allRequests.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _filterType == 'boarding' ? Icons.home_outlined :
                  _filterType == 'adoption' ? Icons.favorite_outline :
                  Icons.inbox_outlined,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  _filterType == 'all'
                      ? 'No sent requests'
                      : 'No $_filterType sent requests',
                  style: const TextStyle(fontSize: 18, color: Colors.grey),
                ),
              ],
            ),
          );
        }

        // Sort by timestamp descending
        allRequests.sort((a, b) {
          final aTime = a['timestamp'] as Timestamp?;
          final bTime = b['timestamp'] as Timestamp?;
          if (aTime == null || bTime == null) return 0;
          return bTime.compareTo(aTime);
        });

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: allRequests.length,
          itemBuilder: (context, index) {
            final request = allRequests[index];
            if (request['type'] == 'boarding') {
              return _buildRequestCard(
                request['data'],
                isSent: true,
                docId: request['docId'],
                isAdoption: false,
              );
            } else {
              return _buildAdoptionCard(
                request['data'],
                isSent: true,
                docId: request['docId'],
              );
            }
          },
        );
      },
    );
  }

  Widget _buildReceivedRequests() {
    return StreamBuilder<List<QuerySnapshot>>(
      stream: _combinedReceivedStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData) {
          return const Center(
            child: Text(
              'No received requests',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
          );
        }

        final boardingDocs = snapshot.data![0].docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return data['petSitterId'] == widget.currentUserId;
        }).toList();

        final adoptionDocs = snapshot.data![1].docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return data['ownerId'] == widget.currentUserId;
        }).toList();

        // Combine and sort
        final allRequests = <Map<String, dynamic>>[];

        // Add boarding requests if filter allows
        if (_filterType == 'all' || _filterType == 'boarding') {
          for (var doc in boardingDocs) {
            final data = doc.data() as Map<String, dynamic>;
            allRequests.add({
              'type': 'boarding',
              'docId': doc.id,
              'data': data,
              'timestamp': data['createdAt'],
            });
          }
        }

        // Add adoption requests if filter allows
        if (_filterType == 'all' || _filterType == 'adoption') {
          for (var doc in adoptionDocs) {
            final data = doc.data() as Map<String, dynamic>;
            allRequests.add({
              'type': 'adoption',
              'docId': doc.id,
              'data': data,
              'timestamp': data['requestedAt'],
            });
          }
        }

        if (allRequests.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _filterType == 'boarding' ? Icons.home_outlined :
                  _filterType == 'adoption' ? Icons.favorite_outline :
                  Icons.inbox_outlined,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  _filterType == 'all'
                      ? 'No received requests'
                      : 'No $_filterType received requests',
                  style: const TextStyle(fontSize: 18, color: Colors.grey),
                ),
              ],
            ),
          );
        }

        allRequests.sort((a, b) {
          final aTime = a['timestamp'] as Timestamp?;
          final bTime = b['timestamp'] as Timestamp?;
          if (aTime == null || bTime == null) return 0;
          return bTime.compareTo(aTime);
        });

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: allRequests.length,
          itemBuilder: (context, index) {
            final request = allRequests[index];
            if (request['type'] == 'boarding') {
              return _buildRequestCard(
                request['data'],
                isSent: false,
                docId: request['docId'],
                isAdoption: false,
              );
            } else {
              return _buildAdoptionCard(
                request['data'],
                isSent: false,
                docId: request['docId'],
              );
            }
          },
        );
      },
    );
  }

  Stream<List<QuerySnapshot>> _combinedSentStream() {
    final boardingStream = FirebaseFirestore.instance
        .collection('Boarding_Service')
        .where('userId', isEqualTo: widget.currentUserId)
        .snapshots();

    final adoptionStream = FirebaseFirestore.instance
        .collection('Adoption_Service')
        .where('requesterId', isEqualTo: widget.currentUserId)
        .snapshots();

    return boardingStream.asyncExpand((boardingSnapshot) {
      return adoptionStream.map((adoptionSnapshot) {
        return [boardingSnapshot, adoptionSnapshot];
      });
    });
  }

  Stream<List<QuerySnapshot>> _combinedReceivedStream() {
    final boardingStream = FirebaseFirestore.instance
        .collection('Boarding_Service')
        .snapshots();

    final adoptionStream = FirebaseFirestore.instance
        .collection('Adoption_Service')
        .snapshots();

    return boardingStream.asyncExpand((boardingSnapshot) {
      return adoptionStream.map((adoptionSnapshot) {
        return [boardingSnapshot, adoptionSnapshot];
      });
    });
  }

  Widget _buildAdoptionCard(Map<String, dynamic> data, {required bool isSent, required String docId}) {
    final petName = data['petName'] ?? 'Unknown Pet';
    final requestStatus = data['request_status'] ?? 'pending';
    final requesterId = data['requesterId'] ?? '';
    final ownerId = data['ownerId'] ?? '';

    final bool showCancelButton = isSent && requestStatus.toLowerCase() == 'pending';
    String requestedAt = 'N/A';
    try {
      if (data['requestedAt'] != null) {
        final DateTime date = (data['requestedAt'] as Timestamp).toDate();
        requestedAt = '${date.day}/${date.month}/${date.year}';
      }
    } catch (e) {
      print('Error formatting date: $e');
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
      future: isSent && ownerId.isNotEmpty
          ? FirebaseFirestore.instance.collection('users').doc(ownerId).get()
          : !isSent && requesterId.isNotEmpty
          ? FirebaseFirestore.instance.collection('users').doc(requesterId).get()
          : null,
      builder: (context, userSnapshot) {
        String displayName;

        if (isSent) {
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            displayName = 'To: ...';
          } else if (userSnapshot.hasData && userSnapshot.data != null && userSnapshot.data!.exists) {
            final userData = userSnapshot.data!.data() as Map<String, dynamic>?;
            final ownerName = userData?['name'] ?? 'Unknown Owner';
            displayName = 'To: $ownerName';
          } else {
            displayName = 'To: Unknown Owner';
          }
        } else {
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            displayName = 'From: ...';
          } else if (userSnapshot.hasData && userSnapshot.data != null && userSnapshot.data!.exists) {
            final userData = userSnapshot.data!.data() as Map<String, dynamic>?;
            final requesterName = userData?['name'] ?? 'Unknown User';
            displayName = 'From: $requesterName';
          } else {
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF0C1B4D),
                      Color(0xFF1E3A8A),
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
                          Row(
                            children: [
                              const Icon(Icons.favorite, color: Colors.white, size: 14),
                              const SizedBox(width: 4),
                              const Text(
                                'ADOPTION REQUEST',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            displayName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(Icons.pets, color: Colors.white, size: 16),
                              const SizedBox(width: 4),
                              Text(
                                petName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.white,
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

              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _buildInfoRow(
                      icon: Icons.calendar_today,
                      value: 'Requested: $requestedAt',
                      iconColor: Color(0xFF0C1B4D),
                    ),

                    if (showCancelButton) ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton.icon(
                          onPressed: () => _showCancelAdoptionDialog(docId),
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

  Future<void> _showCancelAdoptionDialog(String docId) async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Cancel Adoption Request',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF0C1B4D),
            ),
          ),
          content: const Text(
            'Are you sure you want to cancel this adoption request? This action cannot be undone.',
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
                  await _cancelAdoptionRequest(docId);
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

  Future<void> _cancelAdoptionRequest(String docId) async {
    try {
      final adoptionSnapshot = await FirebaseFirestore.instance
          .collection('Adoption_Service')
          .doc(docId)
          .get();

      if (!adoptionSnapshot.exists) {
        throw Exception("Adoption request not found");
      }

      final adoptionData = adoptionSnapshot.data() as Map<String, dynamic>;
      final requesterId = adoptionData['requesterId'];
      final ownerId = adoptionData['ownerId'];

      await FirebaseFirestore.instance
          .collection('Adoption_Service')
          .doc(docId)
          .delete();

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(requesterId)
          .get();

      final senderName = userDoc.data()?['name'] ?? 'A user';

      final ownerDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(ownerId)
          .get();

      final ownerToken = ownerDoc.data()?['fcmToken'];

      if (ownerToken != null && ownerToken != '') {
        await sendPushNotification(
          ownerToken,
          title: 'Adoption Request Cancelled',
          body: '$senderName has cancelled their adoption request.',
          bookingId: docId,
        );
        print('✅ Notification sent to owner successfully.');
      } else {
        print('⚠️ No FCM token found for owner $ownerId');
      }

      await FirebaseFirestore.instance.collection('notifications').add({
        'receiverId': ownerId,
        'senderId': requesterId,
        'title': 'Adoption Request Cancelled',
        'body': '$senderName has cancelled their adoption request.',
        'type': 'adoption_cancellation',
        'relatedBookingId': docId,
        'isRead': false,
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Adoption request cancelled successfully.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('Error cancelling adoption request: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error cancelling adoption request: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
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

      await FirebaseFirestore.instance
          .collection('Boarding_Service')
          .doc(docId)
          .delete();

      String senderName = '';
      String receiverToken = '';

      if (cancelledBySitter) {
        final sitterDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(petSitterId)
            .get();
        senderName = sitterDoc.data()?['name'] ?? 'Pet Sitter';

        final userDocSnap = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .get();

        if (userDocSnap.exists &&
            userDocSnap.data()?['fcmToken'] != null &&
            userDocSnap.data()?['fcmToken'] != '') {
          receiverToken = userDocSnap.data()!['fcmToken'];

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
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .get();
        senderName = userDoc.data()?['name'] ?? 'A user';

        final sitterDocSnap = await FirebaseFirestore.instance
            .collection('users')
            .doc(petSitterId)
            .get();

        if (sitterDocSnap.exists &&
            sitterDocSnap.data()?['fcmToken'] != null &&
            sitterDocSnap.data()?['fcmToken'] != '') {
          receiverToken = sitterDocSnap.data()!['fcmToken'];

          await sendPushNotification(
            receiverToken,
            title: 'Request Cancelled',
            body: '$senderName has cancelled their boarding request.',
            bookingId: docId,
          );
          print('FCM sent to sitter successfully.');
        } else {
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

  Widget _buildRequestCard(Map<String, dynamic> data, {required bool isSent, required String docId, required bool isAdoption}) {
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