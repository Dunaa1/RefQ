import 'package:flutter/material.dart';
import 'package:refq_app/data/theme_colors.dart';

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

  PetSitter({
    required this.id,
    required this.name,
    required this.location,
    required this.imageUrl,
    required this.rating,
    required this.reviewCount,
    required this.isAvailable,
    required this.specialty,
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

    // Sample data - Replace this with your actual API call
    // You can use widget.userId here to fetch user-specific data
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
        ),
        PetSitter(
          id: '5',
          name: 'Lisa Anderson',
          location: 'Central, 2.0 km away',
          imageUrl: 'https://i.pravatar.cc/150?img=9',
          rating: 4.6,
          reviewCount: 74,
          isAvailable: true,
          specialty: 'Small Dogs',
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

// Detail Page (Basic Implementation)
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
                  Text(
                    sitter.name,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),

                  Row(
                    children: [
                      Icon(Icons.star, color: Colors.amber[600], size: 24),
                      const SizedBox(width: 6),
                      Text(
                        '${sitter.rating} (${sitter.reviewCount} reviews)',
                        style: const TextStyle(fontSize: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 24),
                      const SizedBox(width: 6),
                      Text(
                        sitter.location,
                        style: const TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  Row(
                    children: [
                      const Icon(Icons.pets, size: 24),
                      const SizedBox(width: 6),
                      Text(
                        'Specialty: ${sitter.specialty}',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: sitter.isAvailable
                          ? Colors.green[50]
                          : Colors.red[50],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          sitter.isAvailable
                              ? Icons.check_circle
                              : Icons.cancel,
                          color: sitter.isAvailable
                              ? Colors.green[700]
                              : Colors.red[700],
                        ),
                        const SizedBox(width: 10),
                        Text(
                          sitter.isAvailable
                              ? 'Currently Available for Boarding'
                              : 'Currently Unavailable',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: sitter.isAvailable
                                ? Colors.green[700]
                                : Colors.red[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  const Text(
                    'About',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Experienced pet sitter with a passion for animal care. I provide a safe, loving environment for your pets while you\'re away.',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[700],
                      height: 1.5,
                    ),
                  ),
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
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: sitter.isAvailable
              ? () {
            // Handle booking with userId
            // You can use widget.userId here
            print('Booking for user: $userId, sitter: ${sitter.id}');
          }
              : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue[600],
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            'Book Now',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}