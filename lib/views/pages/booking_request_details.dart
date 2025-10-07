import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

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
        if (mounted) setState(() => isLoading = false);
        return;
      }

      final userId = doc['userId'];
      final userSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (mounted) {
        setState(() {
          bookingDoc = doc;
          userData = userSnapshot.data();
          isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading booking: $e');
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _updateStatus(String status) async {
    try {
      await FirebaseFirestore.instance
          .collection('Boarding_Service')
          .doc(widget.bookingId)
          .update({'request_status': status});

      await _loadBooking();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Request $status successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (bookingDoc == null || !bookingDoc!.exists) {
      return const Scaffold(body: Center(child: Text('Request not found')));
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
                  Color(0xFF64ADEF), // bright sky blue
                  Color(0xFFC2EBFF), // very light blue
                  Color(0xFF64ADEF), // bright sky blue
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
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.person,
                                  color: Color(0xFF0C1B4D), size: 24),
                              const SizedBox(width: 8),
                              Text(
                                userName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0C1B4D),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          Row(
                            children: [
                              const Icon(Icons.date_range,
                                  color: Color(0xFF0C1B4D), size: 22),
                              const SizedBox(width: 8),
                              Text(
                                dateRange,
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: Color(0xFF0C1B4D),
                                  fontWeight: FontWeight.w500,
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


                          const Text(
                            'Pets:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Color(0xFF0C1B4D),
                            ),
                          ),
                          const SizedBox(height: 6),
                          ...List<Map<String, dynamic>>.from(
                              data['petDetails'] ?? [])
                              .map(
                                (pet) => Padding(
                              padding:
                              const EdgeInsets.symmetric(vertical: 2),
                              child: Text(
                                '- ${pet['petName']} (${pet['petType']})',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF0C1B4D),
                                ),
                              ),
                            ),
                          )
                              .toList(),
                          const SizedBox(height: 20),


                          if (status == 'pending') ...[
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () =>
                                        _updateStatus('accepted'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                      const Color(0xFF0C1B4D),
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                        BorderRadius.circular(10),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 14),
                                    ),
                                    child: const Text(
                                      'Accept',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () =>
                                        _updateStatus('rejected'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red.shade400,
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                        BorderRadius.circular(10),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 14),
                                    ),
                                    child: const Text(
                                      'Reject',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ] else ...[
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
