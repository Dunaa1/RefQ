import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'rate_pet_sitter_page.dart';
import 'custom_top_bar.dart';
import 'custom_bottom_nav_bar.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'stripe_webview_page.dart';


class WalletPage extends StatefulWidget {
  final String userId;

  const WalletPage({super.key, required this.userId});

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  String _selectedFilter = 'all'; // Default filter: show all bookings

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
    final isPaid = booking['is_paid'] as bool? ?? false;
    final now = DateTime.now();
    final endDate = (booking['endDate'] as Timestamp).toDate();
    final createdAt = (booking['createdAt'] as Timestamp).toDate();

    if (bookingStatus == 'completed' || bookingStatus == 'expired') {
      return bookingStatus;
    }

    if (isPaid && bookingStatus != 'paid' && bookingStatus != 'completed') {
      _updateBookingStatus(booking['id'] ?? '', 'paid');
      return 'paid';
    }

    if (bookingStatus == 'pending' && !isPaid) {
      final hoursSinceCreation = now.difference(createdAt).inHours;
      if (hoursSinceCreation >= 24) {
        _updateBookingStatus(booking['id'] ?? '', 'expired');
        return 'expired';
      }
    }

    if ((bookingStatus == 'paid' || isPaid) && bookingStatus != 'completed') {
      if (now.isAfter(endDate)) {
        _updateBookingStatus(booking['id'] ?? '', 'completed');
        return 'completed';
      }
    }

    return bookingStatus;
  }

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
      final hasRated = booking['hasRated'] ?? false;

      if (hasRated) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You have already rated this pet sitter for this booking.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }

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
      _startCheckout(
        bookingId: bookingId,
        totalPrice: (booking['totalPrice'] as num).toDouble(),
        userId: widget.userId,
        customerEmail: null,
      );
    } else if (currentStatus == 'expired') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This booking has expired. Payment was not completed within 24 hours.'),
          backgroundColor: Colors.red,
        ),
      );
    } else if (currentStatus == 'paid') {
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

          // Filter Section
          _buildFilterSection(),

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

// Filter bookings based on selected filter
                final filteredDocs = docs.where((doc) {
                  if (_selectedFilter == 'all') return true;

                  final booking = doc.data() as Map<String, dynamic>;
                  booking['id'] = doc.id;
                  final currentStatus = _calculateCurrentStatus(booking);

                  return currentStatus == _selectedFilter;
                }).toList();

// Sort the filtered list by createdAt descending (most recent first)
                filteredDocs.sort((a, b) {
                  final aBooking = a.data() as Map<String, dynamic>;
                  final bBooking = b.data() as Map<String, dynamic>;

                  final aDate = (aBooking['createdAt'] as Timestamp).toDate();
                  final bDate = (bBooking['createdAt'] as Timestamp).toDate();

                  return bDate.compareTo(aDate); // Descending: latest first
                });

                if (filteredDocs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.filter_list_off,
                          size: 80,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No ${_getStatusText(_selectedFilter)} Bookings',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Try selecting a different filter',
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
                  itemCount: filteredDocs.length,
                  itemBuilder: (context, index) {
                    final doc = filteredDocs[index];
                    final booking = doc.data() as Map<String, dynamic>;
                    final bookingId = doc.id;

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

  Widget _buildFilterSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterChip('all', 'All', Icons.view_list),
            const SizedBox(width: 8),
            _buildFilterChip('pending', 'Pending', Icons.payment),
            const SizedBox(width: 8),
            _buildFilterChip('paid', 'Paid', Icons.done_all),
            const SizedBox(width: 8),
            _buildFilterChip('completed', 'Completed', Icons.check_circle),
            const SizedBox(width: 8),
            _buildFilterChip('expired', 'Expired', Icons.error),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String value, String label, IconData icon) {
    final isSelected = _selectedFilter == value;
    final color = value == 'all' ? const Color(0xFF429FF2) : _getStatusColor(value);

    return FilterChip(
      selected: isSelected,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: isSelected ? Colors.white : color,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : color,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ],
      ),
      selectedColor: color,
      backgroundColor: color.withOpacity(0.1),
      checkmarkColor: Colors.white,
      side: BorderSide(
        color: color.withOpacity(isSelected ? 1.0 : 0.3),
        width: 1.5,
      ),
      onSelected: (selected) {
        setState(() {
          _selectedFilter = value;
        });
      },
    );
  }

  Widget _buildBookingSummaryCard(Map<String, dynamic> booking, String bookingId) {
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
                  }),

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
                            ? (hasRated ? 'Already rated ⭐' : 'Tap to rate pet sitter ⭐')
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
  Future<void> _startCheckout({
    required String bookingId,
    required double totalPrice,
    required String userId,
    String? customerEmail,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please sign in first'), backgroundColor: Colors.red),
        );
        return;
      }

      setState(() {}); // لو تبين تعرضي لودر فوق

      // region مهم: خليه ثابت عندك مثل التيم us-central1
      final functions = FirebaseFunctions.instanceFor(region: 'us-central1');
      final callable  = functions.httpsCallable('createCheckoutSession');

      final int amountHalalas = (totalPrice * 100).toInt();

      final result = await callable.call({
        'amountHalalas': amountHalalas,
        'currency': 'sar',
        'bookingId': bookingId,
        'userId': userId,
        'customerEmail': user.email, // نستخدم إيميل الحساب المسجل
      });

      final data = result.data as Map<String, dynamic>;
      final stripeUrl = data['url'] as String?;

      if (stripeUrl == null || stripeUrl.isEmpty) {
        throw Exception('Failed to get Stripe URL');
      }

      // افتح Stripe داخل WebView مباشرة
      final success = await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => StripeWebViewPage(url: stripeUrl)),
      );

      if (success == true) {
        // تحديث حالة الحجز بعد نجاح الدفع
        await FirebaseFirestore.instance
            .collection('Boarding_Service')
            .doc(bookingId)
            .update({
          'booking_status': 'paid',
          'is_paid': true,
          'payment_completed_at': FieldValue.serverTimestamp(),
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Payment successful!'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Payment failed: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() {});
    }
  }

}