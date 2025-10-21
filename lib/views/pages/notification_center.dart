import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:refq_app/views/pages/request_notifications_page.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  String? userId;

  @override
  void initState() {
    super.initState();
  }

  // ✅ جعل كل الإشعارات غير الطلبات مقروءة عند الخروج
  Future<void> _markAllAsReadExceptRequests() async {
    if (userId == null) return;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('notifications')
          .where('receiverId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      for (var doc in snapshot.docs) {
        final title = (doc.data()['title'] ?? '').toString();
        if (!title.contains('New Boarding Request') &&
            !title.contains('New Adoption Request')) {
          await doc.reference.update({'isRead': true});
        }
      }
    } catch (e) {
      debugPrint('Error marking notifications as read: $e');
    }
  }

  @override
  void dispose() {
    _markAllAsReadExceptRequests();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          return const Scaffold(
            body: Center(child: Text("Not logged in")),
          );
        }

        userId = user.uid;

        // Streams لكل من Boarding و Adoption Requests
        final boardingStream = FirebaseFirestore.instance
            .collection('Boarding_Service')
            .where('petSitterId', isEqualTo: userId)
            .where('request_status', isEqualTo: 'pending')
            .snapshots();

        final adoptionStream = FirebaseFirestore.instance
            .collection('Adoption_Service')
            .where('ownerId', isEqualTo: userId)
            .where('request_status', isEqualTo: 'pending')
            .snapshots();

        // Stream الإشعارات غير المقروءة
        final notificationsStream = FirebaseFirestore.instance
            .collection('notifications')
            .where('receiverId', isEqualTo: userId)
            .where('isRead', isEqualTo: false)
            .snapshots();

        return Scaffold(
          backgroundColor: Colors.white,
          body: Column(
            children: [
              // ✅ الهيدر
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
                        'Notifications',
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

              // ✅ زر Requests مع عداد مباشر
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: StreamBuilder<QuerySnapshot>(
                  stream: boardingStream,
                  builder: (context, boardingSnap) {
                    int boardingCount = boardingSnap.data?.docs.length ?? 0;

                    return StreamBuilder<QuerySnapshot>(
                      stream: adoptionStream,
                      builder: (context, adoptionSnap) {
                        int adoptionCount = adoptionSnap.data?.docs.length ?? 0;
                        final newRequestsCount = boardingCount + adoptionCount;

                        return StreamBuilder<QuerySnapshot>(
                          stream: notificationsStream,
                          builder: (context, notificationsSnap) {
                            int unreadNotificationsCount =
                                notificationsSnap.data?.docs.length ?? 0;

                            // ✅ Combine only pending requests (boarding + adoption)
                            final totalPendingRequests = boardingCount + adoptionCount;

                            return InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const RequestNotificationsPage(),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(20),
                              splashColor: Colors.blue.withOpacity(0.1),
                              highlightColor: Colors.blue.withOpacity(0.05),
                              child: Container(
                                height: 55,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.blue.withOpacity(0.18),
                                      blurRadius: 14,
                                      spreadRadius: 2,
                                      offset: const Offset(0, 6),
                                    ),
                                    BoxShadow(
                                      color: Colors.white.withOpacity(0.6),
                                      blurRadius: 8,
                                      offset: const Offset(-2, -2),
                                    ),
                                  ],
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: 20),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        if (totalPendingRequests > 0)
                                          Container(
                                            padding: const EdgeInsets.all(4),
                                            margin: const EdgeInsets.only(right: 8),
                                            decoration: BoxDecoration(
                                              color: Colors.blue,
                                              shape: BoxShape.circle,
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.blue.withOpacity(0.5),
                                                  blurRadius: 4,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ],
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              '$totalPendingRequests',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        const Text(
                                          'Requests',
                                          style: TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF0C1B4D),
                                            letterSpacing: 0.3,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Icon(
                                      Icons.arrow_forward_ios,
                                      size: 18,
                                      color: Color(0xFF0C1B4D),
                                    ),
                                  ],
                                ),
                              ),
                            );

                          },
                        );
                      },
                    );
                  },
                ),
              ),

              // ✅ قائمة الإشعارات
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('notifications')
                      .where('receiverId', isEqualTo: userId)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(
                        child: Text(
                          "No notifications yet.",
                          style: TextStyle(color: Color(0xFF0C1B4D)),
                        ),
                      );
                    }

                    final notifications = snapshot.data!.docs.toList();
                    notifications.sort((a, b) {
                      final tsA =
                          (a['timestamp'] as Timestamp?)?.toDate() ?? DateTime(0);
                      final tsB =
                          (b['timestamp'] as Timestamp?)?.toDate() ?? DateTime(0);
                      return tsB.compareTo(tsA);
                    });

                    return ListView.builder(
                      padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      itemCount: notifications.length,
                      itemBuilder: (context, index) {
                        final data =
                        notifications[index].data() as Map<String, dynamic>;
                        final bool isRead = data['isRead'] == true;
                        final Timestamp? ts = data['timestamp'] as Timestamp?;
                        final DateTime? dateTime = ts?.toDate();
                        final String timeText = dateTime != null
                            ? DateFormat('MMM d, h:mm a').format(dateTime)
                            : '';
                        final title = (data['title'] ?? '').toString();

                        // نستثني Requests من قائمة النوتيفيكيشنز
                        if (title == 'New Boarding Request' ||
                            title == 'New Adoption Request') {
                          return const SizedBox.shrink();
                        }

                        return FutureBuilder<DocumentSnapshot>(
                          future: FirebaseFirestore.instance
                              .collection('users')
                              .doc(data['senderId'])
                              .get(),
                          builder: (context, userSnapshot) {
                            Widget senderAvatar = const CircleAvatar(
                              radius: 20,
                              backgroundColor: Colors.grey,
                              child: Icon(Icons.person, color: Colors.white),
                            );

                            if (userSnapshot.hasData &&
                                userSnapshot.data!.exists) {
                              final userData =
                              userSnapshot.data!.data() as Map<String, dynamic>;
                              final photoUrl = userData['profile_photo'] as String?;
                              final name = userData['name'] as String? ?? '';

                              if (photoUrl != null && photoUrl.isNotEmpty) {
                                senderAvatar = CircleAvatar(
                                  radius: 20,
                                  backgroundImage: NetworkImage(photoUrl),
                                );
                              } else if (name.isNotEmpty) {
                                senderAvatar = CircleAvatar(
                                  radius: 20,
                                  backgroundColor: Colors.blue,
                                  child: Text(
                                    name[0].toUpperCase(),
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold),
                                  ),
                                );
                              }
                            }

                            return Container(
                              margin: const EdgeInsets.only(bottom: 18),
                              decoration: BoxDecoration(
                                color:
                                isRead ? Colors.white : Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.blue.withOpacity(0.12),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2)),
                                ],
                                border: Border.all(
                                  color: Colors.blue.withOpacity(0.1),
                                  width: 1,
                                ),
                              ),
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  senderAvatar,
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              title
                                                  .toLowerCase()
                                                  .contains('cancel')
                                                  ? Icons.cancel
                                                  : Icons.notifications_active,
                                              color: title
                                                  .toLowerCase()
                                                  .contains('cancel')
                                                  ? Colors.red
                                                  : const Color(0xFF0C1B4D),
                                              size: 22,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                data['title'] ?? 'No Title',
                                                style: TextStyle(
                                                  fontWeight: isRead
                                                      ? FontWeight.normal
                                                      : FontWeight.bold,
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
                                              color: Color(0xFF0C1B4D)),
                                        ),
                                        if (timeText.isNotEmpty) ...[
                                          const SizedBox(height: 8),
                                          Text(
                                            timeText,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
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
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
