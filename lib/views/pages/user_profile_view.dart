import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:refq_app/features/pets/data/repositories/pets_repository.dart';
import 'package:refq_app/features/pets/presentation/screens/create_pet_screen.dart';
import 'package:refq_app/models/pet.dart';
import 'package:refq_app/views/pages/pet_card.dart';
import 'package:refq_app/views/pages/user_profile_controller.dart';
import 'package:refq_app/views/pages/edit_user_profile_view.dart';
import 'package:refq_app/views/pages/custom_top_bar.dart';
import 'package:refq_app/views/pages/custom_bottom_nav_bar.dart';

class ProfilePage extends StatefulWidget {
  final String currentUserId;
  const ProfilePage({super.key, required this.currentUserId});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _repo = PetsRepository();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UserProfileController>().initializeUser(widget.currentUserId);
    });
  }

  void _openCreatePet() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreatePetScreen()),
    );
    setState(() {});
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
                  return const Center(child: CircularProgressIndicator(color: Color(0xFF429FF2)));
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
                        child: Container(
                          width: 140,
                          height: 140,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFFF6C12F),
                          ),
                          child: user.profilePhotoBase64 != null && user.profilePhotoBase64!.isNotEmpty
                              ? ClipOval(
                            child: Image.memory(
                              base64Decode(user.profilePhotoBase64!),
                              fit: BoxFit.cover,
                            ),
                          )
                              : const Icon(Icons.person, size: 80, color: Color(0xFF000000)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: Text(
                          user.name.isNotEmpty ? user.name : 'user name',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w500, color: Color(0xFF000000)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: SizedBox(
                          width: 160,
                          height: 44,
                          child: ElevatedButton(
                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfilePage())),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF429FF2),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: const Text('Edit Profile'),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('My Pets', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                          ElevatedButton(
                            onPressed: _openCreatePet,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0C1B4D),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            ),
                            child: const Text('Add Pet'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      StreamBuilder<List<Pet>>(
                        stream: _repo.streamUserPets(widget.currentUserId),
                        builder: (context, snap) {
                          if (snap.connectionState == ConnectionState.waiting) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }
                          final pets = snap.data ?? [];
                          if (pets.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Center(child: Text('No pets yet')),
                            );
                          }
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 14,
                              mainAxisExtent: 280,
                            ),
                            itemCount: pets.length,
                            itemBuilder: (_, i) {
                              return PetCard(
                                pet: pets[i],
                                bgColor: const Color(0xFFC2EBFF),
                                onTap: () {},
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
}
