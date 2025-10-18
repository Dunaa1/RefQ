import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';
import 'boarding_service.dart';
import 'adoption_page.dart';
import 'custom_top_bar.dart';
import 'custom_bottom_nav_bar.dart';
import 'pet_sitter_info_page.dart';
import 'pet_details_page.dart';
import '../widgets/pet_sitter_details.dart';
import 'pet_sitter_models.dart';
import 'pet.dart';
import 'pet_card.dart';

class ServicesPage extends StatefulWidget {
  final String currentUserId;

  const ServicesPage({super.key, required this.currentUserId});

  @override
  State<ServicesPage> createState() => _ServicesPageState();
}

class _ServicesPageState extends State<ServicesPage> {
  bool isPetSitter = false;
  String userName = '';
  List<Pet> randomPets = [];
  List<DocumentSnapshot> randomPetSitters = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    await _checkIfPetSitter();
    await _fetchUserName();
    await _fetchRandomPets();
    await _fetchRandomPetSitters();
    setState(() {
      isLoading = false;
    });
  }

  // Fetch user name from database
  Future<void> _fetchUserName() async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.currentUserId)
          .get();

      if (userDoc.exists) {
        setState(() {
          userName = userDoc.data()?['name'] ?? 'User';
        });
      }
    } catch (e) {
      print('Error fetching user name: $e');
    }
  }

  // Fetch 5 random pets for adoption
  Future<void> _fetchRandomPets() async {
    try {
      final petsSnapshot = await FirebaseFirestore.instance
          .collection('pets')
          .where('isForAdoption', isEqualTo: true)
          .get();

      if (petsSnapshot.docs.isNotEmpty) {
        var allPets = petsSnapshot.docs
            .map((doc) => Pet.fromMap(doc.id, doc.data()))
            .toList();
        allPets.shuffle(Random());
        setState(() {
          randomPets = allPets.take(5).toList();
        });
      }
    } catch (e) {
      print('Error fetching random pets: $e');
    }
  }

  // Fetch 5 random pet sitters with their user data
  Future<void> _fetchRandomPetSitters() async {
    try {
      final petSittersSnapshot = await FirebaseFirestore.instance
          .collection('petSitter')
          .get();

      if (petSittersSnapshot.docs.isNotEmpty) {
        // Filter out the current user from the pet sitters list
        var allPetSitters = petSittersSnapshot.docs
            .where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return data['user_id'] != widget.currentUserId;
        })
            .toList();

        allPetSitters.shuffle(Random());
        setState(() {
          randomPetSitters = allPetSitters.take(5).toList();
        });
      }
    } catch (e) {
      print('Error fetching random pet sitters: $e');
    }
  }

  // Check if the current user is a pet sitter and if their pet sitter document is empty
  Future<void> _checkIfPetSitter() async {
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.currentUserId)
        .get();
    final userData = userDoc.data();

    if (userData != null && userData['is_pet_sitter'] == true) {
      final petSitterQuery = await FirebaseFirestore.instance
          .collection('petSitter')
          .where('user_id', isEqualTo: widget.currentUserId)
          .get();

      if (petSitterQuery.docs.isEmpty) {
        setState(() {
          isPetSitter = true;
        });
        _showPetSitterDialog();
      }
    }
  }

  // Show the pop-up dialog for pet sitters
  void _showPetSitterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Complete Your Pet Sitter Info"),
        content: const Text("Please complete your pet sitter information."),
        actions: [
          TextButton(
            onPressed: () async {
              try {
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(widget.currentUserId)
                    .update({'is_pet_sitter': false});

                setState(() {
                  isPetSitter = false;
                });

                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                        'Pet Sitter status has been disabled',
                        style: TextStyle(color: Colors.white),
                      ),
                      backgroundColor: Colors.grey[700],
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      duration: const Duration(seconds: 3),
                    ),
                  );
                }
              } catch (e) {
                print('Error updating pet sitter status: $e');
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text("Skip"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PetSitterInfoPage(userId: widget.currentUserId),
                ),
              );
            },
            child: Ink(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0C1B4D), Color(0xFF3A4F9A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: const Text(
                  "Continue",
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPetCard(Pet pet) {
    // Helper function to format species with title case
    String _titleCase(String s) {
      if (s.isEmpty) return s;
      return s[0].toUpperCase() + s.substring(1).toLowerCase();
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PetDetailsPage(pet: pet),
          ),
        );
      },
      child: Container(
        width: 180,
        margin: const EdgeInsets.only(right: 18),
        child: Stack(
          children: [
            // Main card with gradient and premium styling
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF64ADEF),
                    Color(0xFFC2EBFF),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF64ADEF).withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                    spreadRadius: 0,
                  ),
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                    spreadRadius: 0,
                  ),
                ],
                border: Border.all(
                  color: Colors.white.withOpacity(0.2),
                  width: 2,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Pet Image with overlay gradient
                  Flexible(
                    fit: FlexFit.tight,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(22),
                          ),
                          child: pet.imageUrl.trim().isNotEmpty
                              ? Image.network(
                            pet.imageUrl.trim(),
                            fit: BoxFit.cover,
                            filterQuality: FilterQuality.high,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Color(0xFF0C1B4D),
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      const Color(0xFF64ADEF).withOpacity(0.3),
                                      const Color(0xFFC2EBFF).withOpacity(0.3),
                                    ],
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.pets_rounded,
                                  size: 50,
                                  color: Color(0xFF0C1B4D),
                                ),
                              );
                            },
                          )
                              : Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  const Color(0xFF64ADEF).withOpacity(0.3),
                                  const Color(0xFFC2EBFF).withOpacity(0.3),
                                ],
                              ),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.pets_rounded,
                              size: 50,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        // Subtle gradient overlay for depth
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: Container(
                            height: 40,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  Colors.black.withOpacity(0.3),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Premium info section
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          const Color(0xFF64ADEF),
                          const Color(0xFFC2EBFF),
                        ],
                      ),
                    ),
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          pet.name,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: Color(0xFF0C1B4D),
                            height: 1.2,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Premium Species Badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                            border: Border.all(
                              color: const Color(0xFF0C1B4D).withOpacity(0.2),
                              width: 2,
                            ),
                          ),
                          child: Text(
                            _titleCase(pet.species),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0C1B4D),
                              height: 1.2,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Premium badge indicator (top right corner)
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.95),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.favorite_rounded,
                  size: 16,
                  color: Color(0xFF64ADEF),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPetSitterCard(DocumentSnapshot sitterDoc) {
    final sitterData = sitterDoc.data() as Map<String, dynamic>;

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('users')
          .doc(sitterData['user_id'])
          .get(),
      builder: (context, snapshot) {
        String sitterName = 'Unknown';
        String imageUrl = '';
        double rating = 0.0;

        if (snapshot.hasData && snapshot.data!.exists) {
          final userData = snapshot.data!.data() as Map<String, dynamic>;
          sitterName = userData['name'] ?? 'Unknown';
          imageUrl = userData['profile_photo'] ?? '';
        }

        final dynamic ratingValue = sitterData['average_rating'];
        rating = ratingValue is num ? ratingValue.toDouble() : 0.0;

        return GestureDetector(
          onTap: () async {
            try {
              final String userId = sitterData['user_id'] ?? '';

              if (userId.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Unable to load sitter information')),
                );
                return;
              }

              final userDoc = await FirebaseFirestore.instance
                  .collection('users')
                  .doc(userId)
                  .get();

              if (!userDoc.exists) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('User not found')),
                );
                return;
              }

              final userData = userDoc.data() as Map<String, dynamic>;

              final petSitter = PetSitter.fromFirestore(
                userId: userId,
                userData: userData,
                petSitterData: sitterData,
              );

              if (mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PetSitterDetailPage(
                      sitter: petSitter,
                      userId: widget.currentUserId,
                    ),
                  ),
                );
              }
            } catch (e) {
              print('Error loading pet sitter details: $e');
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            }
          },
          child: Container(
            width: 180,
            margin: const EdgeInsets.only(right: 18),
            child: Stack(
              children: [
                // Main card with gradient and premium styling
                Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF64ADEF),
                        Color(0xFFC2EBFF),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF64ADEF).withOpacity(0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                        spreadRadius: 0,
                      ),
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                        spreadRadius: 0,
                      ),
                    ],
                    border: Border.all(
                      color: Colors.white.withOpacity(0.2),
                      width: 2,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Profile Image with overlay gradient
                      Flexible(
                        fit: FlexFit.tight,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(22),
                              ),
                              child: imageUrl.isNotEmpty
                                  ? Image.network(
                                imageUrl,
                                fit: BoxFit.cover,
                                filterQuality: FilterQuality.high,
                                loadingBuilder: (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return Center(
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  );
                                },
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          const Color(0xFF64ADEF).withOpacity(0.3),
                                          const Color(0xFFC2EBFF).withOpacity(0.3),
                                        ],
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.person_rounded,
                                      size: 50,
                                      color: Colors.white,
                                    ),
                                  );
                                },
                              )
                                  : Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      const Color(0xFF64ADEF).withOpacity(0.3),
                                      const Color(0xFFC2EBFF).withOpacity(0.3),
                                    ],
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.person_rounded,
                                  size: 50,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            // Subtle gradient overlay for depth
                            Positioned(
                              bottom: 0,
                              left: 0,
                              right: 0,
                              child: Container(
                                height: 40,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: [
                                      Colors.black.withOpacity(0.3),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Premium info section
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              const Color(0xFF64ADEF),
                              const Color(0xFFC2EBFF),
                            ],
                          ),
                        ),
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              sitterName,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                color: Color(0xFF0C1B4D),
                                height: 1.2,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Premium Rating Badge
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.5),
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                                border: Border.all(
                                  color: const Color(0xFF0C1B4D).withOpacity(0.2),
                                  width: 2,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.star_rounded,
                                    color: Color(0xFFFFB800),
                                    size: 16,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    rating.toStringAsFixed(1),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0C1B4D),
                                      height: 1.2,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Premium badge indicator (top right corner)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.95),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.verified_rounded,
                      size: 16,
                      color: Color(0xFF64ADEF),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const CustomTopBar(title: 'Services'),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : Container(
              color: Colors.white,
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Greeting
                      Text(
                        'Hi, $userName!',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0C1B4D),
                        ),
                      ),
                      const SizedBox(height: 30),

                      // Adoption Section
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AdoptionPage(
                                userId: widget.currentUserId,
                              ),
                            ),
                          );
                        },
                        child: Row(
                          children: [
                            const Text(
                              'Adopt Pets!',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0C1B4D),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF3A4F9A).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.arrow_forward_ios_rounded,
                                color: Colors.black,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 280,
                        child: randomPets.isEmpty
                            ? const Center(
                            child: Text('No pets available for adoption'))
                            : ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: randomPets.length,
                          itemBuilder: (context, index) {
                            return _buildPetCard(randomPets[index]);
                          },
                        ),
                      ),
                      const SizedBox(height: 30),

                      // Pet Sitter Section
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BoardingServicePage(
                                userId: widget.currentUserId,
                              ),
                            ),
                          );
                        },
                        child: Row(
                          children: [
                            const Text(
                              'Find Pet Sitter',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0C1B4D),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF3A4F9A).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.arrow_forward_ios_rounded,
                                color: Colors.black,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 220,
                        child: randomPetSitters.isEmpty
                            ? const Center(
                            child: Text('No pet sitters available'))
                            : ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: randomPetSitters.length,
                          itemBuilder: (context, index) {
                            return _buildPetSitterCard(
                                randomPetSitters[index]);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: CustomBottomNavBar(
        currentUserId: widget.currentUserId,
        currentPage: NavBarPage.services,
      ),
    );
  }
}