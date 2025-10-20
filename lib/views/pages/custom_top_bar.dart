import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'welcome_page.dart';
import 'package:refq_app/views/pages/notification_center.dart';
import 'chat_list_page.dart';
import 'chat_service.dart';

class CustomTopBar extends StatelessWidget {
  final String title;
  final bool showLogout; // NEW

  const CustomTopBar({
    super.key,
    required this.title,
    this.showLogout = false, // default false
  });

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Container();
    }

    final userId = user.uid;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF64ADEF),
            Color(0xFFC2EBFF),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Left side - Logout icon only if showLogout is true
              if (showLogout)
                IconButton(
                  onPressed: () async {
                    try {
                      await FirebaseAuth.instance.signOut();
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (context) => const WelcomePage(),
                        ),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Logout failed: $e')),
                      );
                    }
                  },
                  icon: const Icon(
                    Icons.logout_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                )
              else
                const SizedBox(width: 48), // preserve spacing

              // Center - Title
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 0.3,
                ),
              ),

              // Right side - Notification and chat icons
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Notification icon with combined badge
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('Boarding_Service')
                        .where('petSitterId', isEqualTo: userId)
                        .where('request_status', isEqualTo: 'pending')
                        .snapshots(),
                    builder: (context, boardingSnap) {
                      int boardingCount = boardingSnap.data?.docs.length ?? 0;

                      return StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('Adoption_Service')
                            .where('ownerId', isEqualTo: userId)
                            .where('request_status', isEqualTo: 'pending')
                            .snapshots(),
                        builder: (context, adoptionSnap) {
                          int adoptionCount = adoptionSnap.data?.docs.length ?? 0;

                          return StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('notifications')
                                .where('receiverId', isEqualTo: userId)
                                .where('isRead', isEqualTo: false)
                                .snapshots(),
                            builder: (context, notifSnap) {
                              int notificationCount = notifSnap.data?.docs.length ?? 0;
                              final totalCount =
                                  boardingCount + adoptionCount + notificationCount;

                              return Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  IconButton(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                          const NotificationsPage(),
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.notifications_outlined,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                  if (totalCount > 0)
                                    Positioned(
                                      right: 8,
                                      top: 8,
                                      child: Container(
                                        padding: const EdgeInsets.all(5),
                                        decoration: const BoxDecoration(
                                          color: Colors.red,
                                          shape: BoxShape.circle,
                                        ),
                                        constraints: const BoxConstraints(
                                          minWidth: 18,
                                          minHeight: 18,
                                        ),
                                        child: Text(
                                          totalCount > 9
                                              ? '9+'
                                              : totalCount.toString(),
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          );
                        },
                      );
                    },
                  ),

                  // Chat icon with unread count badge
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('chatRooms')
                        .where('participants', arrayContains: user.uid)
                        .snapshots(),
                    builder: (context, snapshot) {
                      int totalUnreadCount = 0;

                      if (snapshot.hasData) {
                        for (var doc in snapshot.data!.docs) {
                          Map<String, dynamic> data =
                          doc.data() as Map<String, dynamic>;
                          Map<String, dynamic> unreadCount =
                              data['unreadCount'] ?? {};
                          totalUnreadCount += (unreadCount[user.uid] as int?) ?? 0;
                        }
                      }

                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          IconButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ChatListPage(),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.chat_bubble_outline_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          if (totalUnreadCount > 0)
                            Positioned(
                              right: 8,
                              top: 8,
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 18,
                                  minHeight: 18,
                                ),
                                child: Text(
                                  totalUnreadCount > 9
                                      ? '9+'
                                      : totalUnreadCount.toString(),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
