import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:refq_app/views/pages/booking_request_details.dart';

class RequestNotificationsPage extends StatefulWidget {
  const RequestNotificationsPage({super.key});

  @override
  State<RequestNotificationsPage> createState() =>
      _RequestNotificationsPageState();
}

class _RequestNotificationsPageState extends State<RequestNotificationsPage> {
  String? userId;

  @override
  void initState() {
    super.initState();
    userId = FirebaseAuth.instance.currentUser?.uid;
  }

  @override
  Widget build(BuildContext context) {
    if (userId == null) {
      return const Scaffold(
        body: Center(child: Text("Not logged in")),
      );
    }

    // ✅ Stream for "New Boarding Request" notifications only
    final requestsStream = FirebaseFirestore.instance
        .collection('notifications')
        .where('receiverId', isEqualTo: userId)
        .snapshots();

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // ✅ نفس الهيدر بالضبط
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
                      onPressed: () {
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ✅ نفس طريقة عرض القائمة
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: requestsStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text(
                      "No requests yet.",
                      style: TextStyle(color: Color(0xFF0C1B4D)),
                    ),
                  );
                }

                // ✅ فلترة الإشعارات لتشمل فقط "New Boarding Request"
                final allNotifications = snapshot.data!.docs.toList();
                final requests = allNotifications.where((doc) {
                  final title = (doc['title'] ?? '').toString();
                  return title.contains('New Boarding Request');
                }).toList();

                if (requests.isEmpty) {
                  return const Center(
                    child: Text(
                      "No requests yet.",
                      style: TextStyle(color: Color(0xFF0C1B4D)),
                    ),
                  );
                }

                // ✅ ترتيب الإشعارات زمنيًا
                requests.sort((a, b) {
                  final tsA =
                      (a['timestamp'] as Timestamp?)?.toDate() ?? DateTime(0);
                  final tsB =
                      (b['timestamp'] as Timestamp?)?.toDate() ?? DateTime(0);
                  return tsB.compareTo(tsA);
                });

                return ListView.builder(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  itemCount: requests.length,
                  itemBuilder: (context, index) {
                    final data =
                    requests[index].data() as Map<String, dynamic>;

                    final bool isRead = data['isRead'] == true;
                    final Timestamp? ts = data['timestamp'] as Timestamp?;
                    final DateTime? dateTime = ts?.toDate();
                    final String timeText = dateTime != null
                        ? DateFormat('MMM d, h:mm a').format(dateTime)
                        : '';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 18),
                      decoration: BoxDecoration(
                        color: isRead
                            ? Colors.white
                            : Colors.grey.shade200, // unread background
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blue.withOpacity(0.12),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                        border: Border.all(
                          color: Colors.blue.withOpacity(0.1),
                          width: 1,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ✅ النقطة الزرقاء للي ما قراه المستخدم
                            if (!isRead)
                              Container(
                                width: 10,
                                height: 10,
                                margin:
                                const EdgeInsets.only(top: 6, right: 10),
                                decoration: const BoxDecoration(
                                  color: Colors.blue,
                                  shape: BoxShape.circle,
                                ),
                              )
                            else
                              const SizedBox(width: 20),

                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.pets, color: Color(0xFF0C1B4D), size: 22),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          // ✅ العنوان ديناميكي حسب حالة القراءة
                                          isRead
                                              ? (data['title']?.replaceAll('New ', '') ?? 'Boarding Request')
                                              : (data['title'] ?? 'New Boarding Request'),
                                          style: TextStyle(
                                            fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                                            fontSize: 16,
                                            color: const Color(0xFF0C1B4D),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    data['body'] ?? '',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Color(0xFF0C1B4D),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  if (timeText.isNotEmpty)
                                    Text(
                                      timeText,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  const SizedBox(height: 10),
// ✅ زر "View Request" محسّن
                                  // ✅ زر "View Request" باللون الكحلي المتناسق
                                  // ✅ زر "View Request" بدون إطار وبستايل أنيق
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      onPressed: () async {
                                        try {
                                          await FirebaseFirestore.instance
                                              .collection('notifications')
                                              .doc(requests[index].id)
                                              .update({'isRead': true});

                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => BookingRequestDetailsPage(
                                                bookingId: data['relatedBookingId'],
                                              ),
                                            ),
                                          );
                                        } catch (e) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text('Error updating notification: $e')),
                                          );
                                        }
                                      },
                                      icon: const Icon(
                                        Icons.open_in_new,
                                        size: 18,
                                        color: Color(0xFF0C1B4D),
                                      ),
                                      label: const Text(
                                        'View Request',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF0C1B4D),
                                        ),
                                      ),
                                      style: TextButton.styleFrom(
                                        foregroundColor: const Color(0xFF0C1B4D),
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        overlayColor: const Color(0xFF64ADEF).withOpacity(0.1), // تأثير عند اللمس
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                      ),
                                    ),
                                  ),



                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
