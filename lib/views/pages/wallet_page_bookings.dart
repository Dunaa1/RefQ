import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'payment_page.dart';
import 'rate_pet_sitter_page.dart';
import 'custom_top_bar.dart';
import 'custom_bottom_nav_bar.dart';

class WalletPage extends StatefulWidget {
  final String userId;

  const WalletPage({Key? key, required this.userId}) : super(key: key);

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  @override
  void initState() {
    super.initState();
    _checkAndUpdateBookingStatuses();
  }

  // Check and update booking statuses based on conditions
  Future<void> _checkAndUpdateBookingStatuses() async {
    try {
      final now = DateTime.now();

      // Get all accepted bookings for the current user
      final bookingsSnapshot = await FirebaseFirestore.instance
          .collection('Boarding_Service')
          .where('userId', isEqualTo: widget.userId)
          .where('request_status', isEqualTo: 'accepted')
          .get();

      for (var doc in bookingsSnapshot.docs) {
        final data = doc.data();
        final endDate = (data['endDate'] as Timestamp).toDate();
        final bookingStatus = data['booking_status'] as String?;
        final createdAt = (data['createdAt'] as Timestamp).toDate();

        // If end date has passed and status is still pending, mark as completed
        if (now.isAfter(endDate) && bookingStatus == 'pending') {
          await FirebaseFirestore.instance
              .collection('Boarding_Service')
              .doc(doc.id)
              .update({'booking_status': 'completed'});
        }

        // If payment not completed within 24 hours, mark as expired
        if (bookingStatus == 'pending') {
          final hoursSinceCreation = now.difference(createdAt).inHours;
          if (hoursSinceCreation >= 24) {
            await FirebaseFirestore.instance
                .collection('Boarding_Service')
                .doc(doc.id)
                .update({'booking_status': 'expired'});
          }
        }
      }
    } catch (e) {
      print('Error updating booking statuses: $e');
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'completed':
        return 'Completed';
      case 'pending':
        return 'Pending Payment';
      case 'expired':
        return 'Expired';
      case 'paid':
        return 'Paid';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'completed':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'expired':
        return Colors.red;
      case 'paid':
        return Color(0xFF0C1B4D);
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'completed':
        return Icons.check_circle;
      case 'pending':
        return Icons.payment;
      case 'expired':
        return Icons.error;
      case 'paid':
        return Icons.done_all;
      default:
        return Icons.info;
    }
  }

  void _handleBookingTap(Map<String, dynamic> booking, String bookingId) {
    final status = booking['booking_status'] as String;

    if (status == 'completed') {
      // Navigate to rating page
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RatePetSitterPage(
            bookingId: bookingId,
            petSitterId: booking['petSitterId'],
            petSitterName: booking['petSitterName'],
            userId: widget.userId,
          ),
        ),
      ).then((_) => setState(() {}));
    } else if (status == 'pending') {
      // Navigate to payment page
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentPage(
            bookingId: bookingId,
            totalPrice: booking['totalPrice'].toDouble(),
            userId: widget.userId,
          ),
        ),
      ).then((_) => setState(() {}));
    } else if (status == 'expired') {
      // Show expired message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This booking has expired. Payment was not completed within 24 hours.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const CustomTopBar(title: 'Wallet'),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('Boarding_Service')
                  .where('userId', isEqualTo: widget.userId)
                  .where('request_status', isEqualTo: 'accepted')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF429FF2),
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 80,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No Bookings Yet',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Your accepted bookings will appear here',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final doc = snapshot.data!.docs[index];
                    final booking = doc.data() as Map<String, dynamic>;
                    final bookingId = doc.id;

                    return _buildBookingSummaryCard(booking, bookingId);
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: CustomBottomNavBar(
        currentUserId: widget.userId,
        currentPage: NavBarPage.wallet,
      ),
    );
  }

  Widget _buildBookingSummaryCard(Map<String, dynamic> booking, String bookingId) {
    final status = booking['booking_status'] as String? ?? 'pending';
    final startDate = (booking['startDate'] as Timestamp).toDate();
    final endDate = (booking['endDate'] as Timestamp).toDate();
    final totalPrice = booking['totalPrice'];
    final numberOfDays = booking['numberOfDays'];
    final petSitterName = booking['petSitterName'] ?? 'Unknown';
    final petDetails = List<Map<String, dynamic>>.from(booking['petDetails'] ?? []);

    final dateFormat = DateFormat('MMM dd, yyyy');

    return GestureDetector(
      onTap: () => _handleBookingTap(booking, bookingId),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(
            color: _getStatusColor(status).withOpacity(0.3),
            width: 2,
          ),
        ),
        child: Column(
          children: [
            // Status Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: _getStatusColor(status).withOpacity(0.1),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(14),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _getStatusIcon(status),
                    color: _getStatusColor(status),
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _getStatusText(status),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _getStatusColor(status),
                    ),
                  ),
                  const Spacer(),
                  if (status == 'pending' || status == 'completed')
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                      color: _getStatusColor(status),
                    ),
                ],
              ),
            ),

            // Booking Details
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Pet Sitter Name
                  Row(
                    children: [
                      const Icon(Icons.person, color: Color(0xFF0C1B4D), size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Pet Sitter: $petSitterName',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0C1B4D),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 12),

                  // Dates
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Start Date',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              dateFormat.format(startDate),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward, size: 20, color: Colors.grey),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(
                              'End Date',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              dateFormat.format(endDate),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Pets
                  const Text(
                    'Pets:',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...petDetails.map((pet) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.pets, size: 16, color: Color(0xFF429FF2)),
                          const SizedBox(width: 8),
                          Text(
                            '${pet['petName']} (${pet['petType']}) - ${pet['pricePerDay']} SAR/day',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ],
                      ),
                    );
                  }).toList(),

                  const SizedBox(height: 16),

                  // Total
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0C1B4D).withOpacity(0.05),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total ($numberOfDays days)',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '$totalPrice SAR',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0C1B4D),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Action hint
                  if (status == 'completed' || status == 'pending') ...[
                    const SizedBox(height: 12),
                    Center(
                      child: Text(
                        status == 'completed'
                            ? 'Tap to rate pet sitter'
                            : 'Tap to complete payment',
                        style: TextStyle(
                          fontSize: 13,
                          color: _getStatusColor(status),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}