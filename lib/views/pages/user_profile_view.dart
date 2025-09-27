import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:refq_app/views/pages/pets_repository.dart';
import 'package:refq_app/views/pages/create_pet_screen.dart';
import 'package:refq_app/views/pages/pet.dart';
import 'package:refq_app/views/pages/pet_card.dart';
import 'package:refq_app/views/pages/user_profile_controller.dart';
import 'package:refq_app/views/pages/edit_user_profile_view.dart';
import 'package:refq_app/views/pages/custom_top_bar.dart';
import 'package:refq_app/views/pages/custom_bottom_nav_bar.dart';
import 'package:refq_app/views/pages/edit_pet_details_page.dart';

class ProfilePage extends StatefulWidget {
  final String currentUserId;
  const ProfilePage({super.key, required this.currentUserId});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _repo = PetsRepository();
  List<Pet> _userPets = [];
  bool _petsLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UserProfileController>().initializeUser(widget.currentUserId);
    });

    _repo.streamUserPets(widget.currentUserId).listen((pets) {
      setState(() {
        _userPets = pets;
        _petsLoading = false;
      });
    });
  }

  void _openCreatePet() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreatePetScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const CustomTopBar(title: "Profile"),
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
                          child: (user.photoUrl == null || user.photoUrl!.isEmpty)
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
                                setState(() {});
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
                      // roles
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
                        const Text('Pet Sitter', style: TextStyle(fontSize: 16)),

                      if (!user.isVolunteer && !user.isPetSitter)
                        const Text(
                          'No role selected',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),

                      // Pets grid with "For Adoption" curved label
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
                                  borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                            ),
                            child: const Text('Add Pet'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _petsLoading
                          ? const Center(child: CircularProgressIndicator())
                          : _userPets.isEmpty
                          ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(child: Text('No pets yet')),
                      )
                          : GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          mainAxisExtent: 300,
                        ),
                        itemCount: _userPets.length,
                        itemBuilder: (_, i) {
                          final pet = _userPets[i];
                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              PetCard(
                                pet: pet,
                                bgColor: pet.isForAdoption
                                    ? const Color(0xFFC2EBFF)
                                    : const Color(0xFFFFE0B2),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          EditPetDetailsPage(pet: pet),
                                    ),
                                  );
                                },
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
                                              'Remove from Adoption'),
                                          content: const Text(
                                              'Do you want to remove this pet from adoption?'),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx, false),
                                              child: const Text('Cancel'),
                                            ),
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx, true),
                                              child: const Text(
                                                'Yes',
                                                style: TextStyle(
                                                    color: Colors.red),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (confirm == true) {
                                        await FirebaseFirestore.instance
                                            .collection('pets')
                                            .doc(pet.id)
                                            .update({'isForAdoption': false});
                                        setState(() {
                                          _userPets[i] =
                                              pet.copyWith(isForAdoption: false);
                                        });
                                      }
                                    },
                                    child: ClipRRect(
                                      borderRadius:
                                      const BorderRadius.vertical(
                                          top: Radius.circular(28)),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 6),
                                        color: const Color(0xFF64ADEF),
                                        alignment: Alignment.center,
                                        child: const Text(
                                          'For Adoption',
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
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
}