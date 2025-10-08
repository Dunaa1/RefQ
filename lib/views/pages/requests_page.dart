import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:refq_app/views/pages/custom_bottom_nav_bar.dart';
import 'package:refq_app/views/pages/custom_top_bar.dart';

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
            final data = snapshot.data!.docs[index].data() as Map<String, dynamic>;
            return _buildRequestCard(data, isSent: true);
          },
        );
      },
    );
  }

  Widget _buildReceivedRequests() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('Boarding_Service')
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
            final data = filteredDocs[index].data() as Map<String, dynamic>;
            return _buildRequestCard(data, isSent: false);
          },
        );
      },
    );
  }

  Widget _buildRequestCard(Map<String, dynamic> data, {required bool isSent}) {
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
            gradient: const LinearGradient(
              colors: [
                Color(0xFF0C1B4D),
                Color(0xFF64ADEF),


              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        displayName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        requestStatus.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    const Icon(Icons.pets, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      '$petName ($petType)',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                Row(
                  children: [
                    const Icon(Icons.calendar_today, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      '$startDate - $endDate',
                      style: const TextStyle(fontSize: 14, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                Row(
                  children: [
                    const Icon(Icons.access_time, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      '$numberOfDays days',
                      style: const TextStyle(fontSize: 14, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                Row(
                  children: [
                    const Icon(Icons.attach_money, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Total: $totalPrice SAR',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),

                if (bookingStatus != 'pending') ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.info_outline, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Booking Status: ${bookingStatus.toUpperCase()}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}