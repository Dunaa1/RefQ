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
        return const Color(0xFF64ADEF);
      case 'expired':
        return Colors.red;
      case 'paid':
        return const Color(0xFF0C1B4D);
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

  // Calculate status on-the-fly based on booking data
  String _calculateCurrentStatus(Map<String, dynamic> booking) {
    final bookingStatus = booking['booking_status'] as String? ?? 'pending';
    final isPaid = booking['is_paid'] as bool? ?? false; // Payment status (boolean)
    final now = DateTime.now();
    final endDate = (booking['endDate'] as Timestamp).toDate();
    final createdAt = (booking['createdAt'] as Timestamp).toDate();

    // If already completed or expired, return as-is
    if (bookingStatus == 'completed' || bookingStatus == 'expired') {
      return bookingStatus;
    }

    // Check if payment was completed (is_paid is true)
    if (isPaid && bookingStatus != 'paid' && bookingStatus != 'completed') {
      // Update booking_status to 'paid' if payment is completed
      _updateBookingStatus(booking['id'] ?? '', 'paid');
      return 'paid';
    }

    // For PENDING bookings (not yet paid)
    if (bookingStatus == 'pending' && !isPaid) {
      // Check if 24 hours have passed since creation - should be expired
      final hoursSinceCreation = now.difference(createdAt).inHours;
      if (hoursSinceCreation >= 24) {
        // Update in Firestore asynchronously (non-blocking)
        _updateBookingStatus(booking['id'] ?? '', 'expired');
        return 'expired';
      }
    }

    // For PAID bookings only - check if service is completed
    if ((bookingStatus == 'paid' || isPaid) && bookingStatus != 'completed') {
      // Check if end date has passed - service is completed
      if (now.isAfter(endDate)) {
        // Update in Firestore asynchronously (non-blocking)
        _updateBookingStatus(booking['id'] ?? '', 'completed');
        return 'completed';
      }
    }

    return bookingStatus;
  }

  // Update status without blocking UI
  Future<void> _updateBookingStatus(String bookingId, String newStatus) async {
    if (bookingId.isEmpty) return;

    try {
      await FirebaseFirestore.instance
          .collection('Boarding_Service')
          .doc(bookingId)
          .update({'booking_status': newStatus});
    } catch (e) {
      print('Error updating booking status: $e');
    }
  }

  void _handleBookingTap(Map<String, dynamic> booking, String bookingId, String currentStatus) {
    if (currentStatus == 'completed') {
      // Check if already rated
      final hasRated = booking['hasRated'] ?? false;

      if (hasRated) {
        // Show message that pet sitter has already been rated
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You have already rated this pet sitter for this booking.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }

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
      );
    } else if (currentStatus == 'pending') {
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
      );
    } else if (currentStatus == 'expired') {
      // Show expired message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This booking has expired. Payment was not completed within 24 hours.'),
          backgroundColor: Colors.red,
        ),
      );
    } else if (currentStatus == 'paid') {
      // Show message that service is in progress
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Service is in progress. You can rate after the service is completed.'),
          backgroundColor: Color(0xFF0C1B4D),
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
              // Temporarily removed orderBy until index is created
              // .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF429FF2),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error: ${snapshot.error}'),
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

                final docs = snapshot.data!.docs;

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final booking = doc.data() as Map<String, dynamic>;
                    final bookingId = doc.id;

                    // Add the document ID to the booking data for status updates
                    booking['id'] = bookingId;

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
    // Calculate the current status dynamically
    final currentStatus = _calculateCurrentStatus(booking);
    final hasRated = booking['hasRated'] ?? false;

    final startDate = (booking['startDate'] as Timestamp).toDate();
    final endDate = (booking['endDate'] as Timestamp).toDate();
    final totalPrice = booking['totalPrice'];
    final numberOfDays = booking['numberOfDays'];
    final petSitterName = booking['petSitterName'] ?? 'Unknown';
    final petDetails = List<Map<String, dynamic>>.from(booking['petDetails'] ?? []);

    final dateFormat = DateFormat('MMM dd, yyyy');

    return GestureDetector(
      onTap: () => _handleBookingTap(booking, bookingId, currentStatus),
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
            color: _getStatusColor(currentStatus).withOpacity(0.3),
            width: 2,
          ),
        ),
        child: Column(
          children: [
            // Status Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: _getStatusColor(currentStatus).withOpacity(0.1),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(14),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _getStatusIcon(currentStatus),
                    color: _getStatusColor(currentStatus),
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _getStatusText(currentStatus),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _getStatusColor(currentStatus),
                    ),
                  ),
                  const Spacer(),
                  if (currentStatus == 'pending' || currentStatus == 'completed')
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                      color: _getStatusColor(currentStatus),
                    ),
                  // Show rated badge if already rated
                  if (currentStatus == 'completed' && hasRated)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.amber,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.star, size: 14, color: Colors.white),
                          SizedBox(width: 4),
                          Text(
                            'Rated',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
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
                      Expanded(
                        child: Text(
                          'Pet Sitter: $petSitterName',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0C1B4D),
                          ),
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
                          Expanded(
                            child: Text(
                              '${pet['petName']} (${pet['petType']}) - ${pet['pricePerDay']} SAR/day',
                              style: const TextStyle(fontSize: 13),
                            ),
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
                  if (currentStatus == 'completed' || currentStatus == 'pending') ...[
                    const SizedBox(height: 12),
                    Center(
                      child: Text(
                        currentStatus == 'completed'
                            ? (hasRated ? 'Already rated ⭐' : 'Tap to rate pet sitter')
                            : 'Tap to complete payment',
                        style: TextStyle(
                          fontSize: 13,
                          color: _getStatusColor(currentStatus),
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