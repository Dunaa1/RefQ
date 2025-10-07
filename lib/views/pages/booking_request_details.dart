import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class BookingRequestDetailsPage extends StatefulWidget {
  final String bookingId;

  const BookingRequestDetailsPage({super.key, required this.bookingId});

  @override
  State<BookingRequestDetailsPage> createState() => _BookingRequestDetailsPageState();
}

class _BookingRequestDetailsPageState extends State<BookingRequestDetailsPage> {
  DocumentSnapshot? bookingDoc;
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
      if (mounted) {
        setState(() {
          bookingDoc = doc;
          isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading booking: $e');
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> _updateStatus(String status) async {
    try {
      await FirebaseFirestore.instance
          .collection('Boarding_Service')
          .doc(widget.bookingId)
          .update({'request_status': status});

      // بعد التحديث، نعيد تحميل البيانات علشان تتحدث الصفحة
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Details'),
        backgroundColor: const Color(0xFF0C1B4D),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('User ID: ${data['userId']}'),
            Text('Status: ${data['request_status']}'),
            Text('Total Price: ${data['totalPrice']} SAR'),
            const SizedBox(height: 12),
            const Text('Pets:', style: TextStyle(fontWeight: FontWeight.bold)),
            ...List<Map<String, dynamic>>.from(data['petDetails'] ?? [])
                .map((pet) => Text('- ${pet['petName']} (${pet['petType']})'))
                .toList(),
            const Spacer(),

            if (status == 'pending') ...[
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _updateStatus('accepted'),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                      child: const Text('Accept'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _updateStatus('rejected'),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                      child: const Text('Reject'),
                    ),
                  ),
                ],
              ),
            ] else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: status == 'accepted'
                      ? Colors.green.withOpacity(0.1)
                      : Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'This request was $status.',
                  style: TextStyle(
                    color: status == 'accepted'
                        ? Colors.green[800]
                        : Colors.red[800],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
