import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'custom_top_bar.dart';
import 'custom_bottom_nav_bar.dart';

class RatePetSitterPage extends StatefulWidget {
  final String bookingId;
  final String petSitterId;
  final String petSitterName;
  final String userId;

  const RatePetSitterPage({
    super.key,
    required this.bookingId,
    required this.petSitterId,
    required this.petSitterName,
    required this.userId,
  });

  @override
  State<RatePetSitterPage> createState() => _RatePetSitterPageState();
}

class _RatePetSitterPageState extends State<RatePetSitterPage> {
  int _rating = 0;
  bool _isSubmitting = false;
  bool _hasAlreadyRated = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkIfAlreadyRated();
  }

  Future<void> _checkIfAlreadyRated() async {
    try {
      final bookingDoc = await FirebaseFirestore.instance
          .collection('Boarding_Service')
          .doc(widget.bookingId)
          .get();

      if (bookingDoc.exists) {
        final data = bookingDoc.data();
        if (mounted) {
          setState(() {
            _hasAlreadyRated = data != null && data['hasRated'] == true;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      print('Error checking rating status: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _submitRating() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a rating'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // Create the rating document
      await FirebaseFirestore.instance.collection('ratings').add({
        'booking_id': widget.bookingId,
        'pet_sitter_id': widget.petSitterId,
        'user_id': widget.userId,
        'rating': _rating,
        'review': '',
        'created_at': FieldValue.serverTimestamp(),
      });

      // Mark booking as rated
      await FirebaseFirestore.instance
          .collection('Boarding_Service')
          .doc(widget.bookingId)
          .update({
        'hasRated': true,
        'rated_at': FieldValue.serverTimestamp(),
      });

      // Calculate and update pet sitter's average rating
      await _updatePetSitterAverageRating();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Thank you for your feedback!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error submitting rating: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _updatePetSitterAverageRating() async {
    try {
      // Get all ratings for this pet sitter
      final ratingsSnapshot = await FirebaseFirestore.instance
          .collection('ratings')
          .where('pet_sitter_id', isEqualTo: widget.petSitterId)
          .get();

      if (ratingsSnapshot.docs.isNotEmpty) {
        double totalRating = 0;
        for (var doc in ratingsSnapshot.docs) {
          totalRating += (doc.data()['rating'] as num).toDouble();
        }
        double averageRating = totalRating / ratingsSnapshot.docs.length;

        // Update pet sitter's average rating
        final petSitterQuery = await FirebaseFirestore.instance
            .collection('petSitter')
            .where('user_id', isEqualTo: widget.petSitterId)
            .limit(1)
            .get();

        if (petSitterQuery.docs.isNotEmpty) {
          // Use set with merge to create fields if they don't exist
          await FirebaseFirestore.instance
              .collection('petSitter')
              .doc(petSitterQuery.docs.first.id)
              .set({
            'average_rating': averageRating,
            'total_ratings': ratingsSnapshot.docs.length,
          }, SetOptions(merge: true));
        }
      }
    } catch (e) {
      print('Error updating average rating: $e');
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show loading while checking rating status
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            const CustomTopBar(title: 'Rate Pet Sitter'),
            const Expanded(
              child: Center(
                child: CircularProgressIndicator(
                  color: Color(0xFF429FF2),
                ),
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

    // Show already rated screen
    if (_hasAlreadyRated) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            const CustomTopBar(title: 'Rate Pet Sitter'),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.check_circle,
                        size: 100,
                        color: Colors.green.shade400,
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Already Rated',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0C1B4D),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'You have already submitted a rating for this booking.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 32),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0C1B4D),
                          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                        ),
                        child: const Text('Go Back'),
                      ),
                    ],
                  ),
                ),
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

    // Show rating form
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const CustomTopBar(title: 'Rate Pet Sitter'),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Spacer(),
                          // Header
                          Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFC2EBFF).withOpacity(0.3),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.person,
                                  size: 60,
                                  color: Color(0xFF0C1B4D),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                widget.petSitterName,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0C1B4D),
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'How was your experience?',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 40),

                          // Rating Stars
                          const Text(
                            'Your Rating',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0C1B4D),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            children: List.generate(5, (index) {
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _rating = index + 1;
                                  });
                                },
                                child: Icon(
                                  index < _rating ? Icons.star : Icons.star_border,
                                  size: 50,
                                  color: index < _rating
                                      ? Colors.amber
                                      : Colors.grey.shade400,
                                ),
                              );
                            }),
                          ),

                          if (_rating > 0) ...[
                            const SizedBox(height: 8),
                            Text(
                              _getRatingText(_rating),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.amber.shade700,
                              ),
                            ),
                          ],

                          const SizedBox(height: 40),

                          // Submit Button
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              onPressed: _isSubmitting ? null : _submitRating,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0C1B4D),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 3,
                              ),
                              child: _isSubmitting
                                  ? const CircularProgressIndicator(color: Colors.white)
                                  : const Text(
                                'Submit Rating',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const Spacer(),
                        ],
                      ),
                    ),
                  ),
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

  String _getRatingText(int rating) {
    switch (rating) {
      case 1:
        return 'Poor';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      case 4:
        return 'Very Good';
      case 5:
        return 'Excellent';
      default:
        return '';
    }
  }
}