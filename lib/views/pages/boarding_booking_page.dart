import 'package:flutter/material.dart';
import 'package:refq_app/data/notifications_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:refq_app/views/pages/pet_sitter_models.dart';
import 'package:firebase_auth/firebase_auth.dart';


import '../../features/pets/data/models/pet.dart';

class BoardingBookingPage extends StatefulWidget {
  final PetSitter sitter;
  final String userId;

  const BoardingBookingPage({
    super.key,
    required this.sitter,
    required this.userId,
  });

  @override
  State<BoardingBookingPage> createState() => _BoardingBookingPageState();
}

class _BoardingBookingPageState extends State<BoardingBookingPage> {
  DateTime? startDate;
  DateTime? endDate;
  List<Pet> userPets = [];
  List<String> selectedPetIds = [];
  Map<String, List<Map<String, dynamic>>> petBookingPeriods = {};
  bool isLoadingPets = true;
  bool isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadUserPets();
  }

  Future<void> _loadUserPets() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('pets')
          .where('ownerId', isEqualTo: widget.userId)
          .get();

      final pets = snapshot.docs
          .map((doc) => Pet.fromMap(doc.id, doc.data()))
          .toList();

      // Get all bookings for the user
      final bookingSnapshot = await FirebaseFirestore.instance
          .collection('Boarding_Service')
          .where('userId', isEqualTo: widget.userId)
          .get();

      // Store booking periods for each pet
      final petPeriods = <String, List<Map<String, dynamic>>>{};

      for (var bookingDoc in bookingSnapshot.docs) {
        final requestStatus = bookingDoc.data()['request_status'];
        final bookingStatus = bookingDoc.data()['booking_status'];

        // Only check bookings that are pending or (accepted AND not expired)
        // Skip if booking_status is 'expired'
        if (bookingStatus == 'expired') {
          continue; // Skip expired bookings
        }

        if (requestStatus == 'pending' || requestStatus == 'accepted') {
          final petDetails = List<Map<String, dynamic>>.from(
              bookingDoc.data()['petDetails'] ?? []
          );

          final startTimestamp = bookingDoc.data()['startDate'] as Timestamp;
          final endTimestamp = bookingDoc.data()['endDate'] as Timestamp;
          final bookingStart = startTimestamp.toDate();
          final bookingEnd = endTimestamp.toDate();

          for (var detail in petDetails) {
            final petId = detail['petId'];
            if (!petPeriods.containsKey(petId)) {
              petPeriods[petId] = [];
            }
            petPeriods[petId]!.add({
              'start': bookingStart,
              'end': bookingEnd,
              'status': requestStatus,
            });
          }
        }
      }

      setState(() {
        userPets = pets;
        petBookingPeriods = petPeriods;
        isLoadingPets = false;
      });
    } catch (e) {
      setState(() {
        isLoadingPets = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading pets: $e')),
        );
      }
    }
  }

  int _calculateNumberOfDays() {
    if (startDate == null || endDate == null) return 0;
    return endDate!.difference(startDate!).inDays + 1;
  }

  double _getPriceForPet(Pet pet) {
    // Find the price for this pet's species
    final speciesPricing = widget.sitter.speciesPricing.firstWhere(
          (pricing) => pricing.species.toLowerCase() == pet.species.toLowerCase(),
      orElse: () => SpeciesPricing(species: '', icon: '', pricePerDay: 0),
    );
    return speciesPricing.pricePerDay;
  }

  double _calculateTotalPrice() {
    if (startDate == null || endDate == null || selectedPetIds.isEmpty) {
      return 0.0;
    }

    int days = _calculateNumberOfDays();
    double total = 0.0;

    // Calculate price for each selected pet based on their species
    for (String petId in selectedPetIds) {
      final pet = userPets.firstWhere((p) => p.id == petId);
      double pricePerDay = _getPriceForPet(pet);
      total += days * pricePerDay;
    }

    return total;
  }

  bool _isPetAllowed(Pet pet) {
    // Check if the pet's type is in the allowed species
    return widget.sitter.speciesPricing.any(
          (pricing) => pricing.species.toLowerCase() == pet.species.toLowerCase(),
    );
  }

  bool _hasPendingBooking(Pet pet) {
    // Check if pet has any pending bookings
    if (!petBookingPeriods.containsKey(pet.id)) {
      return false;
    }

    final bookings = petBookingPeriods[pet.id]!;
    return bookings.any((booking) => booking['status'] == 'pending');
  }

  bool _isPetAvailable(Pet pet) {
    // If pet has a pending booking, it's unavailable regardless of dates
    if (_hasPendingBooking(pet)) {
      return false;
    }

    // If no dates selected yet, pet is available (if it has no pending bookings)
    if (startDate == null || endDate == null) {
      return true;
    }

    // Check if pet has any bookings
    if (!petBookingPeriods.containsKey(pet.id)) {
      return true;
    }

    final bookings = petBookingPeriods[pet.id]!;

    for (var booking in bookings) {
      final bookingStart = booking['start'] as DateTime;
      final bookingEnd = booking['end'] as DateTime;
      final status = booking['status'] as String;

      // For accepted bookings, check if dates overlap
      if (status == 'accepted') {
        // Check if the new booking overlaps with existing booking
        // Overlap occurs if: new start <= existing end AND new end >= existing start
        if (startDate!.isBefore(bookingEnd.add(const Duration(days: 1))) &&
            endDate!.isAfter(bookingStart.subtract(const Duration(days: 1)))) {
          return false; // Dates overlap
        }
      }
    }

    return true;
  }

  String _getPetUnavailableReason(Pet pet) {
    // Check for pending booking first
    if (_hasPendingBooking(pet)) {
      return 'Pending booking';
    }

    if (!petBookingPeriods.containsKey(pet.id)) {
      return '';
    }

    final bookings = petBookingPeriods[pet.id]!;

    for (var booking in bookings) {
      final status = booking['status'] as String;

      if (status == 'accepted' && startDate != null && endDate != null) {
        final bookingStart = booking['start'] as DateTime;
        final bookingEnd = booking['end'] as DateTime;

        if (startDate!.isBefore(bookingEnd.add(const Duration(days: 1))) &&
            endDate!.isAfter(bookingStart.subtract(const Duration(days: 1)))) {
          return 'Booked ${DateFormat('MMM dd').format(bookingStart)} - ${DateFormat('MMM dd').format(bookingEnd)}';
        }
      }
    }

    return '';
  }

  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStart
          ? (startDate ?? DateTime.now())
          : (endDate ?? startDate ?? DateTime.now()),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          startDate = picked;
          if (endDate != null && endDate!.isBefore(startDate!)) {
            endDate = null;
          }
          // Clear selected pets that are no longer available with new dates
          selectedPetIds.removeWhere((petId) {
            final pet = userPets.firstWhere((p) => p.id == petId);
            return !_isPetAvailable(pet);
          });
        } else {
          if (startDate == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Please select a start date first'),
              ),
            );
            return;
          }
          if (picked.isBefore(startDate!)) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('End date must be after start date'),
              ),
            );
            return;
          }
          endDate = picked;
          // Clear selected pets that are no longer available with new dates
          selectedPetIds.removeWhere((petId) {
            final pet = userPets.firstWhere((p) => p.id == petId);
            return !_isPetAvailable(pet);
          });
        }
      });
    }
  }

  Future<void> _submitBookingRequest() async {
    if (startDate == null || endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select check-in and check-out dates')),
      );
      return;
    }

    if (selectedPetIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one pet')),
      );
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      // Prepare pet details with their prices
      List<Map<String, dynamic>> petDetails = [];
      for (String petId in selectedPetIds) {
        final pet = userPets.firstWhere((p) => p.id == petId);
        petDetails.add({
          'petId': petId,
          'petName': pet.name,
          'petType': pet.species,
          'pricePerDay': _getPriceForPet(pet),
        });
      }

      DocumentReference bookingRef =
      await FirebaseFirestore.instance.collection('Boarding_Service').add({
        'userId': widget.userId,
        'petSitterId': widget.sitter.id,
        'petSitterName': widget.sitter.name,
        'petDetails': petDetails,
        'startDate': Timestamp.fromDate(startDate!),
        'endDate': Timestamp.fromDate(endDate!),
        'numberOfDays': _calculateNumberOfDays(),
        'totalPrice': _calculateTotalPrice(),
        'is_paid': false,
        'request_status': 'pending',
        'booking_status': 'pending',
        'notification_sent': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await FirebaseFirestore.instance.collection('notifications').add({
        'receiverId': widget.sitter.id,
        'senderId': FirebaseAuth.instance.currentUser?.uid,
        'title': 'New Boarding Request',
        'body': 'You received a new boarding request',
        'relatedBookingId': bookingRef.id,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Send push notification
      final sitterDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.sitter.id)
          .get();

      if (sitterDoc.exists && sitterDoc.data()?['fcmToken'] != null) {
        final sitterToken = sitterDoc['fcmToken'];
        await sendPushNotification(
          sitterToken,
          title: 'New Boarding Request',
          body: 'You received a new boarding request!',
          bookingId: bookingRef.id,
        );
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Boarding request sent successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sending request: $e')),
        );
      }
    } finally {
      setState(() {
        isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalPrice = _calculateTotalPrice();
    final numberOfDays = _calculateNumberOfDays();

    // Categorize pets based on their status
    final allowedPets = userPets.where((pet) => _isPetAllowed(pet) && _isPetAvailable(pet)).toList();
    final disallowedPets = userPets.where((pet) => !_isPetAllowed(pet)).toList();
    final unavailablePets = userPets.where((pet) => _isPetAllowed(pet) && !_isPetAvailable(pet)).toList();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Boarding Request',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF64ADEF),
                Color(0xFFC2EBFF),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0C1B4D)),
      ),
      body: isLoadingPets
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Pet Sitter Info Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: Colors.grey[200]!),
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundImage: NetworkImage(widget.sitter.imageUrl),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.sitter.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Accepts: ${widget.sitter.specialty}',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Species Pricing Info
            Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFC2EBFF).withOpacity(0.3),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xFF429FF2).withOpacity(0.3)),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.pets, color: Color(0xFF0C1B4D), size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Species & Prices',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0C1B4D),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...widget.sitter.speciesPricing.map((pricing) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Text(
                                pricing.icon,
                                style: const TextStyle(fontSize: 20),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                pricing.species,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0C1B4D).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${pricing.pricePerDay.toStringAsFixed(0)} SAR/day',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0C1B4D),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),

            // Date Selection Section
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select Dates',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildDateSelector(
                          context,
                          'Check-in',
                          startDate,
                              () => _selectDate(context, true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildDateSelector(
                          context,
                          'Check-out',
                          endDate,
                              () => _selectDate(context, false),
                        ),
                      ),
                    ],
                  ),
                  if (numberOfDays > 0) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline,
                              size: 20, color: Colors.blue[700]),
                          const SizedBox(width: 8),
                          Text(
                            '$numberOfDays ${numberOfDays == 1 ? 'day' : 'days'} selected',
                            style: TextStyle(
                              color: Colors.blue[700],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Pet Selection Section
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select Your Pets',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (userPets.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Center(
                        child: Text(
                          'No pets found. Please add pets to your profile.',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ),
                    )
                  else ...[
                    if (allowedPets.isNotEmpty)
                      ...allowedPets.map((pet) => _buildPetCheckbox(pet, true, true)),
                    if (unavailablePets.isNotEmpty) ...[
                      if (allowedPets.isNotEmpty) const Divider(height: 24),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Icon(Icons.event_busy, size: 16, color: Colors.orange[700]),
                            const SizedBox(width: 8),
                            Text(
                              'Unavailable Pets',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.orange[700],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...unavailablePets.map((pet) => _buildPetCheckbox(pet, true, false)),
                    ],
                    if (disallowedPets.isNotEmpty) ...[
                      if (allowedPets.isNotEmpty || unavailablePets.isNotEmpty)
                        const Divider(height: 24),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          'Not Accepted by This Sitter',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      ...disallowedPets.map((pet) => _buildPetCheckbox(pet, false, true)),
                    ],
                  ],
                ],
              ),
            ),

            // Price Summary Section
            if (selectedPetIds.isNotEmpty)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Price Summary',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ...selectedPetIds.map((petId) {
                      final pet = userPets.firstWhere((p) => p.id == petId);
                      final pricePerDay = _getPriceForPet(pet);
                      final petTotal = numberOfDays * pricePerDay;
                      return _buildPriceRow(
                        '${pet.name} (${pet.species}) × $numberOfDays days',
                        '${petTotal.toStringAsFixed(0)} SAR',
                      );
                    }),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Price',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${totalPrice.toStringAsFixed(0)} SAR',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

            // Submit Button
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isSubmitting ? null : _submitBookingRequest,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0C1B4D),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: isSubmitting
                      ? const SizedBox(
                    height: 10,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                      : const Text(
                    'Send Boarding Request',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateSelector(
      BuildContext context,
      String label,
      DateTime? date,
      VoidCallback onTap,
      ) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.calendar_today, size: 16, color: Colors.grey[700]),
                const SizedBox(width: 8),
                Text(
                  date != null
                      ? DateFormat('MMM dd, yyyy').format(date)
                      : 'Select date',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: date != null ? FontWeight.w600 : FontWeight.normal,
                    color: date != null ? Colors.black87 : Colors.grey[500],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPetCheckbox(Pet pet, bool isAllowed, bool isAvailable) {
    final isSelected = selectedPetIds.contains(pet.id);
    final pricePerDay = _getPriceForPet(pet);
    final canSelect = isAllowed && isAvailable;
    final unavailableReason = !isAvailable ? _getPetUnavailableReason(pet) : '';

    return Opacity(
      opacity: canSelect ? 1.0 : 0.5,
      child: CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          pet.name ?? 'Unknown Pet',
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          '${pet.species ?? 'Unknown'} • ${pet.breed ?? 'Unknown breed'}${canSelect ? ' • ${pricePerDay.toStringAsFixed(0)} SAR/day' : !isAllowed ? ' • Not accepted' : ' • $unavailableReason'}',
          style: TextStyle(
            color: canSelect ? Colors.grey[600] : !isAllowed ? Colors.red[400] : Colors.orange[600],
            fontSize: 13,
          ),
        ),
        value: canSelect ? isSelected : false,
        onChanged: canSelect
            ? (bool? value) {
          setState(() {
            if (value == true) {
              selectedPetIds.add(pet.id);
            } else {
              selectedPetIds.remove(pet.id);
            }
          });
        }
            : null,
        activeColor: Colors.blue,
      ),
    );
  }

  Widget _buildPriceRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[700],
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}