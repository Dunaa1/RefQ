import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:refq_app/data/notifications_helper.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:refq_app/views/pages/chat_page.dart';

class BookingRequestDetailsPage extends StatefulWidget {
  final String bookingId;

  const BookingRequestDetailsPage({super.key, required this.bookingId});

  @override
  State<BookingRequestDetailsPage> createState() =>
      _BookingRequestDetailsPageState();
}

class _BookingRequestDetailsPageState extends State<BookingRequestDetailsPage> {
  DocumentSnapshot? bookingDoc;
  Map<String, dynamic>? userData;
  bool isLoading = true;
  bool isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadBooking();
  }

  Future<void> _loadBooking() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('Boarding_Service')
          .doc(widget.bookingId)
          .get();

      if (!doc.exists) {
        setState(() => isLoading = false);
        return;
      }

      final userId = doc['userId'];
      final userSnapshot =
      await FirebaseFirestore.instance.collection('users').doc(userId).get();

      setState(() {
        bookingDoc = doc;
        userData = userSnapshot.data();
        isLoading = false;
      });
    } catch (e) {
      print('Error loading booking: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> _updateStatus(String status) async {
    if (isSubmitting) return;
    setState(() => isSubmitting = true);

    try {
      final bookingRef = FirebaseFirestore.instance
          .collection('Boarding_Service')
          .doc(widget.bookingId);

      // ✅ تحديث حالة الطلب في قاعدة البيانات
      await bookingRef.update({'request_status': status});

      // ✅ جلب بيانات الطلب بعد التحديث
      final bookingSnapshot = await bookingRef.get();
      final bookingData = bookingSnapshot.data() as Map<String, dynamic>?;
      final userId = bookingData?['userId'];
      final sitterName = bookingData?['petSitterName'] ?? 'Your sitter';

      if (userId == null) {
        print('⚠️ userId is null, cannot send notification');
        return;
      }

      // ✅ إنشاء إشعار داخلي جديد لكل عملية قبول أو رفض
      await FirebaseFirestore.instance.collection('notifications').add({
        'receiverId': userId,
        'title': status == 'accepted'
            ? 'Request Accepted'
            : 'Request Rejected',
        'body': status == 'accepted'
            ? '$sitterName has accepted your boarding request.'
            : '$sitterName has rejected your boarding request.',
        'relatedBookingId': widget.bookingId,
        'type': 'boarding_status_update', // 👈 نوع الإشعار للتمييز
        'isRead': false,
        'timestamp': FieldValue.serverTimestamp(),
      });

      print('✅ Notification added successfully for booking: ${widget.bookingId}');

      // ✅ إرسال إشعار خارجي عبر FCM
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      final userToken = userDoc.data()?['fcmToken'];
      if (userToken != null) {
        await sendPushNotification(
          userToken,
          title: status == 'accepted'
              ? 'Request Accepted'
              : 'Request Rejected',
          body: status == 'accepted'
              ? '$sitterName has accepted your boarding request. You have 24 hours to pay or your request will expire'
              : '$sitterName has rejected your boarding request.',
          bookingId: widget.bookingId,
        );
        print('📩 Push notification sent!');
      } else {
        print('⚠️ No FCM token found for user $userId');
      }

      await _loadBooking();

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
    } catch (e, s) {
      print('❌ Error updating status: $e');
      print(s);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update: $e')),
        );
      }
    } finally {
      setState(() => isSubmitting = false);
    }
  }

  Future<void> _openChat() async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    if (currentUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in to chat'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (bookingDoc == null) return;

    final data = bookingDoc!.data() as Map<String, dynamic>;
    final requestUserId = data['userId'];

    if (requestUserId == null || requestUserId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Request sender information not available'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      // Get user information
      final userName = userData?['name'] ?? 'User';
      final userImage = userData?['imageUrl'] ??
          userData?['profile_photo'] ??
          userData?['profileImage'] ?? '';

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatPage(
            currentUserId: currentUserId,
            otherUserId: requestUserId,
            otherUserName: userName,
            otherUserImage: userImage,
          ),
        ),
      );
    } catch (e) {
      print('Error opening chat: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error opening chat: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (bookingDoc == null || !bookingDoc!.exists) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            // ✅ شريط علوي بنفس ستايل الباقي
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
                      'Request Details',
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
              'This request has been cancelled.',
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

    final data = bookingDoc!.data() as Map<String, dynamic>;
    final status = data['request_status'] ?? 'pending';
    final startDate = (data['startDate'] as Timestamp?)?.toDate();
    final endDate = (data['endDate'] as Timestamp?)?.toDate();
    final dateRange = (startDate != null && endDate != null)
        ? "${DateFormat('MMM dd, yyyy').format(startDate)} → ${DateFormat('MMM dd, yyyy').format(endDate)}"
        : "Dates not available";
    final userName = userData?['name'] ?? 'Unknown User';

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
                    'Request Details',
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
                              Expanded(
                                child: Text(
                                  userName,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0C1B4D),
                                  ),
                                ),
                              ),
                              // Chat button next to name
                              IconButton(
                                icon: const Icon(
                                  Icons.chat_bubble_outline,
                                  color: Color(0xFF64ADEF),
                                  size: 22,
                                ),
                                onPressed: _openChat,
                                tooltip: 'Chat',
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              const Icon(Icons.date_range,
                                  color: Color(0xFF0C1B4D), size: 22),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  dateRange,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    color: Color(0xFF0C1B4D),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              const Icon(Icons.attach_money,
                                  color: Color(0xFF0C1B4D), size: 22),
                              const SizedBox(width: 8),
                              Text(
                                "${data['totalPrice']} SAR",
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: Color(0xFF0C1B4D),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              const Icon(Icons.pets, color: Color(0xFF0C1B4D), size: 22),
                              const SizedBox(width: 8),
                              const Text(
                                'Pets:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Color(0xFF0C1B4D),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ...List<Map<String, dynamic>>.from(data['petDetails'] ?? [])
                              .map(
                                (pet) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Text(
                                ' ${pet['petName']} (${pet['petType']})',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF0C1B4D),
                                ),
                              ),
                            ),
                          )
                              .toList(),

                          const SizedBox(height: 20),
                          if (status == 'pending')
                            Row(
                              children: [
                                // زر Reject على اليسار
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: isSubmitting ? null : () => _updateStatus('rejected'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red.shade400,
                                      disabledBackgroundColor: Colors.grey,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                    ),
                                    child: isSubmitting
                                        ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                        : const Text(
                                      'Reject',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // زر Accept على اليمين
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: isSubmitting ? null : () => _updateStatus('accepted'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green.shade600,
                                      disabledBackgroundColor: Colors.grey,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                    ),
                                    child: isSubmitting
                                        ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                        : const Text(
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