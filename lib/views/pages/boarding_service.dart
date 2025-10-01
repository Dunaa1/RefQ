import 'package:flutter/material.dart';
import 'package:refq_app/data/theme_colors.dart';

// Model for Species Pricing
class SpeciesPricing {
  final String species;
  final String icon; // emoji or icon name
  final double pricePerDay;

  SpeciesPricing({
    required this.species,
    required this.icon,
    required this.pricePerDay,
  });
}

// Model for Pet Sitter
class PetSitter {
  final String id;
  final String name;
  final String location;
  final String imageUrl;
  final double rating;
  final int reviewCount;
  final bool isAvailable;
  final String specialty;
  final List<SpeciesPricing> speciesPricing;

  PetSitter({
    required this.id,
    required this.name,
    required this.location,
    required this.imageUrl,
    required this.rating,
    required this.reviewCount,
    required this.isAvailable,
    required this.specialty,
    required this.speciesPricing,
  });
}

// Main Boarding Service Page (Stateful Widget)
class BoardingServicePage extends StatefulWidget {
  final String userId;

  const BoardingServicePage({super.key, required this.userId});

  @override
  State<BoardingServicePage> createState() => _BoardingServicePageState();
}

class _BoardingServicePageState extends State<BoardingServicePage> {
  List<PetSitter> petSitters = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPetSitters();
  }

  // Load pet sitters data
  Future<void> _loadPetSitters() async {
    setState(() {
      isLoading = true;
    });

    // Simulate API call delay
    await Future.delayed(const Duration(milliseconds: 500));

    // Sample data with species pricing
    setState(() {
      petSitters = [
        PetSitter(
          id: '1',
          name: 'Sarah Johnson',
          location: 'Downtown, 2.5 km away',
          imageUrl: 'https://i.pravatar.cc/150?img=1',
          rating: 4.8,
          reviewCount: 127,
          isAvailable: true,
          specialty: 'Dogs & Cats',
          speciesPricing: [
            SpeciesPricing(species: 'Dog', icon: '🐕', pricePerDay: 45.0),
            SpeciesPricing(species: 'Cat', icon: '🐈', pricePerDay: 35.0),
          ],
        ),
        PetSitter(
          id: '2',
          name: 'Michael Chen',
          location: 'Northside, 3.1 km away',
          imageUrl: 'https://i.pravatar.cc/150?img=12',
          rating: 4.9,
          reviewCount: 203,
          isAvailable: true,
          specialty: 'All Pets',
          speciesPricing: [
            SpeciesPricing(species: 'Dog', icon: '🐕', pricePerDay: 50.0),
            SpeciesPricing(species: 'Cat', icon: '🐈', pricePerDay: 40.0),
            SpeciesPricing(species: 'Bird', icon: '🦜', pricePerDay: 30.0),
            SpeciesPricing(species: 'Rabbit', icon: '🐰', pricePerDay: 35.0),
          ],
        ),
        PetSitter(
          id: '3',
          name: 'Emma Williams',
          location: 'Westend, 1.8 km away',
          imageUrl: 'https://i.pravatar.cc/150?img=5',
          rating: 4.7,
          reviewCount: 89,
          isAvailable: false,
          specialty: 'Dogs Only',
          speciesPricing: [
            SpeciesPricing(species: 'Small Dog', icon: '🐕', pricePerDay: 40.0),
            SpeciesPricing(species: 'Large Dog', icon: '🐕‍🦺', pricePerDay: 55.0),
          ],
        ),
        PetSitter(
          id: '4',
          name: 'David Martinez',
          location: 'Eastside, 4.2 km away',
          imageUrl: 'https://i.pravatar.cc/150?img=13',
          rating: 5.0,
          reviewCount: 156,
          isAvailable: true,
          specialty: 'Exotic Pets',
          speciesPricing: [
            SpeciesPricing(species: 'Reptile', icon: '🦎', pricePerDay: 60.0),
            SpeciesPricing(species: 'Bird', icon: '🦜', pricePerDay: 45.0),
            SpeciesPricing(species: 'Hamster', icon: '🐹', pricePerDay: 25.0),
          ],
        ),
        PetSitter(
          id: '5',
          name: 'Lisa Anderson',
          location: 'Central, 2.0 km away',
          imageUrl: 'https://i.pravatar.cc/150?img=9',
          rating: 4.6,
          reviewCount: 74,
          isAvailable: true,
          specialty: 'Small Pets',
          speciesPricing: [
            SpeciesPricing(species: 'Cat', icon: '🐈', pricePerDay: 38.0),
            SpeciesPricing(species: 'Rabbit', icon: '🐰', pricePerDay: 32.0),
            SpeciesPricing(species: 'Guinea Pig', icon: '🐹', pricePerDay: 28.0),
          ],
        ),
      ];
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Pet Boarding Service',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: Colors.grey[200],
            height: 1,
          ),
        ),
      ),
      body: isLoading
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : petSitters.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.pets,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No pet sitters available',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _loadPetSitters,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: petSitters.length,
          itemBuilder: (context, index) {
            return PetSitterCard(
              sitter: petSitters[index],
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PetSitterDetailPage(
                      sitter: petSitters[index],
                      userId: widget.userId,
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

// Pet Sitter Card Widget
class PetSitterCard extends StatelessWidget {
  final PetSitter sitter;
  final VoidCallback onTap;

  const PetSitterCard({
    Key? key,
    required this.sitter,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        elevation: 2,
        shadowColor: Colors.black.withOpacity(0.1),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Profile Image
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    image: DecorationImage(
                      image: NetworkImage(sitter.imageUrl),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Information
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Name
                      Text(
                        sitter.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Location
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 16,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              sitter.location,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Rating
                      Row(
                        children: [
                          Icon(
                            Icons.star,
                            size: 16,
                            color: Colors.amber[600],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            sitter.rating.toString(),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          Text(
                            ' (${sitter.reviewCount} reviews)',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Availability Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: sitter.isAvailable
                              ? Colors.green[50]
                              : Colors.red[50],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          sitter.isAvailable ? 'Available' : 'Unavailable',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: sitter.isAvailable
                                ? Colors.green[700]
                                : Colors.red[700],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Arrow Icon
                Icon(
                  Icons.chevron_right,
                  color: Colors.grey[400],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Detail Page
class PetSitterDetailPage extends StatelessWidget {
  final PetSitter sitter;
  final String userId;

  const PetSitterDetailPage({
    Key? key,
    required this.sitter,
    required this.userId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(sitter.name),
        backgroundColor: ThemeColors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Image
            Container(
              width: double.infinity,
              height: 300,
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: NetworkImage(sitter.imageUrl),
                  fit: BoxFit.cover,
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name and Rating Section
                  Text(
                    sitter.name,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Icon(Icons.star, color: Colors.amber[600], size: 22),
                      const SizedBox(width: 6),
                      Text(
                        sitter.rating.toString(),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        ' (${sitter.reviewCount} reviews)',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Icon(Icons.location_on, size: 22, color: Colors.grey[700]),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          sitter.location,
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[700],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Availability Status
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: sitter.isAvailable
                            ? [Colors.green[400]!, Colors.green[600]!]
                            : [Colors.red[400]!, Colors.red[600]!],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: (sitter.isAvailable
                              ? Colors.green[300]!
                              : Colors.red[300]!)
                              .withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            sitter.isAvailable
                                ? Icons.check_circle_outline
                                : Icons.cancel_outlined,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            sitter.isAvailable
                                ? 'Available for Boarding'
                                : 'Currently Unavailable',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Species & Pricing Section
                  const Text(
                    'Boarding Services & Pricing',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Daily rates for each pet type',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Species Cards Grid
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.5,
                    ),
                    itemCount: sitter.speciesPricing.length,
                    itemBuilder: (context, index) {
                      final pricing = sitter.speciesPricing[index];
                      return Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.blue[50]!,
                              Colors.blue[100]!,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.blue[200]!,
                            width: 1,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    pricing.icon,
                                    style: const TextStyle(fontSize: 28),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      pricing.species,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'SAR ${pricing.pricePerDay.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue[800],
                                    ),
                                  ),
                                  Text(
                                    '/day',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[700],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 28),

                  // About Section
                  const Text(
                    'About',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: Text(
                      'Experienced pet sitter with a passion for animal care. I provide a safe, loving environment for your pets while you\'re away. Your pet\'s comfort and happiness are my top priorities.',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[700],
                        height: 1.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: ThemeColors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: ElevatedButton(
            onPressed: sitter.isAvailable
                ? () {
              // Handle booking with userId
              print('Booking for user: $userId, sitter: ${sitter.id}');
            }
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue[600],
              disabledBackgroundColor: Colors.grey[300],
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: const Text(
              'Book Now',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}