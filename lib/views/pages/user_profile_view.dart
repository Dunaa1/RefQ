import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:refq_app/views/pages/create_pet_screen.dart';
import 'package:refq_app/views/pages/pet.dart';
import 'package:refq_app/views/pages/pet_card.dart';
import 'package:refq_app/views/pages/user_profile_controller.dart';
import 'package:refq_app/views/pages/edit_user_profile_view.dart';
import 'package:refq_app/views/pages/custom_top_bar.dart';
import 'package:refq_app/views/pages/custom_bottom_nav_bar.dart';
import 'package:refq_app/views/pages/edit_pet_details_page.dart';
import 'package:refq_app/views/pages/stripe_webview_page.dart';
import 'package:cloud_functions/cloud_functions.dart';

class ProfilePage extends StatefulWidget {
  final String currentUserId;
  const ProfilePage({super.key, required this.currentUserId});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Map<String, dynamic>? petSitterData;
  bool isLoadingPetSitter = false;

  void _openCreatePet() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreatePetScreen()),
    );
  }

  void _openEditPet(Pet pet) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditPetDetailsPage(pet: pet),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UserProfileController>().initializeUser(widget.currentUserId);
      _loadPetSitterData();
    });
  }

  Future<void> _loadPetSitterData() async {
    setState(() {
      isLoadingPetSitter = true;
    });

    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('petSitter')
          .where('user_id', isEqualTo: widget.currentUserId)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        setState(() {
          petSitterData = snapshot.docs.first.data() as Map<String, dynamic>;
        });
      }
    } catch (e) {
      print('Error loading pet sitter data: $e');
    } finally {
      setState(() {
        isLoadingPetSitter = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const CustomTopBar(title: "Profile",showLogout: true,),
          Expanded(
            child: Consumer<UserProfileController>(
              builder: (context, controller, _) {
                if (controller.isLoading) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF429FF2),
                    ),
                  );
                }
                final user = controller.currentUser;
                if (user == null) {
                  return const Center(child: Text('No user data available'));
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: ListView(
                    children: [
                      const SizedBox(height: 16),
                      Center(
                        child: CircleAvatar(
                          radius: 70,
                          backgroundColor: const Color(0xFFF6C12F),
                          backgroundImage: user.photoUrl != null &&
                              user.photoUrl!.isNotEmpty
                              ? NetworkImage(user.photoUrl!)
                              : null,
                          child: (user.photoUrl == null ||
                              user.photoUrl!.isEmpty)
                              ? const Icon(Icons.person, size: 80)
                              : null,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: Text(
                          user.name.isNotEmpty ? user.name : 'User Name',
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF000000)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: SizedBox(
                          width: 160,
                          height: 44,
                          child: ElevatedButton(
                            onPressed: () async {
                              final updated = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const EditProfilePage()),
                              );
                              if (updated == true) {
                                await context
                                    .read<UserProfileController>()
                                    .initializeUser(widget.currentUserId);
                                _loadPetSitterData();
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0C1B4D),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                            child: const Text('Edit Profile'),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Roles',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF000000)),
                      ),
                      const SizedBox(height: 12),
                      if (user.isVolunteer)
                        const Text('Volunteer', style: TextStyle(fontSize: 16)),
                      if (user.isPetSitter)
                        const Text('Pet Sitter',
                            style: TextStyle(fontSize: 16)),
                      if (!user.isVolunteer && !user.isPetSitter)
                        const Text(
                          'No role selected',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),

                      // Pet Sitter Information Section
                      if (user.isPetSitter && petSitterData != null) ...[
                        const SizedBox(height: 24),
                        const Divider(thickness: 2),
                        const SizedBox(height: 16),
                        const Text(
                          'Pet Sitter Information',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF000000)),
                        ),
                        const SizedBox(height: 16),

                        _buildPetSitterInfoCard(),
                      ],

                      const SizedBox(height: 24),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('My Pets',
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w700)),
                          ElevatedButton(
                            onPressed: _openCreatePet,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0C1B4D),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Text('Add Pet'),
                                SizedBox(width: 6),
                                Icon(Icons.add, size: 18, color: Colors.white),
                              ],
                            ),
                          )
                        ],
                      ),
                      const SizedBox(height: 12),

                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('pets')
                            .where('ownerId',
                            isEqualTo: widget.currentUserId)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                                child: CircularProgressIndicator());
                          }
                          if (!snapshot.hasData ||
                              snapshot.data!.docs.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Center(child: Text('No pets yet')),
                            );
                          }

                          final pets = snapshot.data!.docs
                              .map((d) => Pet.fromMap(
                              d.id, d.data() as Map<String, dynamic>))
                              .toList();

                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 14,
                              mainAxisExtent: 300,
                            ),
                            itemCount: pets.length,
                            itemBuilder: (_, i) {
                              final pet = pets[i];
                              return Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  PetCard(
                                    pet: pet,
                                    bgColor: pet.isForAdoption
                                        ? const Color(0xFFC2EBFF)
                                        : const Color(0xFFFFE0B2),
                                    onTap: () => _openEditPet(pet),
                                  ),
                                  if (pet.isForAdoption)
                                    Positioned(
                                      top: -12,
                                      left: 0,
                                      right: 0,
                                      child: GestureDetector(
                                        onTap: () async {
                                          final confirm =
                                          await showDialog<bool>(
                                            context: context,
                                            builder: (ctx) => AlertDialog(
                                              title: const Text(
                                                  "Remove from Adoption"),
                                              content: const Text(
                                                  "Are you sure you want to remove this pet from adoption?"),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                          ctx, false),
                                                  child:
                                                  const Text("Cancel"),
                                                ),
                                                ElevatedButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                          ctx, true),
                                                  style: ElevatedButton
                                                      .styleFrom(
                                                    backgroundColor:
                                                    const Color(
                                                        0xFF0C1B4D),
                                                    foregroundColor:
                                                    Colors.white,
                                                  ),
                                                  child: const Text(
                                                      "Yes, Remove"),
                                                ),
                                              ],
                                            ),
                                          );

                                          if (confirm == true) {
                                            await FirebaseFirestore.instance
                                                .collection('pets')
                                                .doc(pet.id)
                                                .update(
                                                {'isForAdoption': false});
                                          }
                                        },
                                        child: ClipRRect(
                                          borderRadius:
                                          const BorderRadius.vertical(
                                              top: Radius.circular(28)),
                                          child: Container(
                                            width: double.infinity,
                                            padding:
                                            const EdgeInsets.symmetric(
                                                vertical: 6),
                                            color: const Color(0xFF64ADEF),
                                            alignment: Alignment.center,
                                            child: const Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment:
                                              CrossAxisAlignment.center,
                                              children: [
                                                Text(
                                                  'For Adoption',
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                                Text(
                                                  '(Tap to remove)',
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    color: Colors.white70,
                                                    fontSize: 12,
                                                    fontWeight:
                                                    FontWeight.normal,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          );
                        },
                      ),

                      const SizedBox(height: 24),
                    ],
                  ),
                );
              },
            ),
          ),
          CustomBottomNavBar(
            currentUserId: widget.currentUserId,
            currentPage: NavBarPage.profile,
          ),
        ],
      ),
    );
  }
// *********************** dashboard
  Future<void> _openStripeDashboard() async {
    try {
      final callable = FirebaseFunctions.instance.httpsCallable('createDashboardLoginLink');
      final result = await callable.call();
      final data = result.data as Map<String, dynamic>;
      final dashboardUrl = data['url'] as String?;

      if (dashboardUrl == null || dashboardUrl.isEmpty) {
        throw Exception('No dashboard URL returned');
      }

      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => StripeWebViewPage(url: dashboardUrl)),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to open dashboard: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildPetSitterInfoCard() {
    if (petSitterData == null) return const SizedBox.shrink();

    final availability = petSitterData!['availability'] ?? false;
    final neighborhood = petSitterData!['district_of_residence'] ?? 'Not specified';
    final speciesNames = List<String>.from(petSitterData!['allowed_species'] ?? []);
    final prices = Map<String, dynamic>.from(petSitterData!['price_of_pet_day'] ?? {});
    final averageRating = (petSitterData!['average_rating'] ?? 0.0).toDouble();
    final totalRatings = petSitterData!['total_ratings'] ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFC2EBFF).withOpacity(0.3),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFF429FF2).withOpacity(0.3)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Availability Status
          Row(
            children: [
              Icon(
                availability ? Icons.check_circle : Icons.cancel,
                color: availability ? Colors.green : Colors.red,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                availability ? 'Available for Boarding' : 'Currently Unavailable',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: availability ? Colors.green.shade700 : Colors.red.shade700,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),

          // Rating Display
          if (totalRatings > 0) ...[
            Row(
              children: [
                const Icon(Icons.star, color: Color(0xFF0C1B4D), size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Your Rating',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0C1B4D),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const SizedBox(width: 28),
                Row(
                  children: List.generate(5, (index) {
                    return Icon(
                      index < averageRating.round()
                          ? Icons.star
                          : Icons.star_border,
                      size: 20,
                      color: Colors.amber,
                    );
                  }),
                ),
                const SizedBox(width: 8),
                Text(
                  '${averageRating.toStringAsFixed(1)} ($totalRatings ${totalRatings == 1 ? 'review' : 'reviews'})',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],

          // Neighborhood
          _buildInfoRow(
            icon: Icons.location_on,
            label: 'Neighborhood',
            value: neighborhood,
          ),

          const SizedBox(height: 16),

          // Species & Prices
          if (speciesNames.isNotEmpty) ...[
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
            ...speciesNames.map((species) {
              final price = prices[species] ?? '0';
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      species,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black87,
                      ),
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
                        '$price SAR/day',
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
// Stripe Dashboard Button (only if fully connected in Stripe)
          if (petSitterData!['stripeAccountId'] != null &&
              petSitterData!['stripeAccountId'].toString().isNotEmpty &&
              petSitterData!['isStripeConnected'] == true) ...[
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _openStripeDashboard,
                icon: const Icon(Icons.open_in_new, color: Colors.white),
                label: const Text(
                  'Open Stripe Dashboard',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0C1B4D),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],


        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFF0C1B4D), size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  color: Colors.black87,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}