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

  List<Pet> _userPets = [];
  bool _petsLoading = true;

  @override
  void initState() {
    super.initState();

    // Initialize user profile
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UserProfileController>().initializeUser(widget.currentUserId);
    });

    // Subscribe to pets stream once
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
    // After returning from adding a pet, refresh is automatic via the stream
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
                      child: CircularProgressIndicator(color: Color(0xFF429FF2)));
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
                          child: user.photoUrl != null && user.photoUrl!.isNotEmpty
                              ? ClipOval(
                            child: Image.network(
                              user.photoUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stack) => const Icon(Icons.person, size: 80),
                            ),
                          )
                              : const Icon(Icons.person, size: 80, color: Color(0xFF000000)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: Text(
                          user.name.isNotEmpty ? user.name : 'User Name',
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w500, color: Color(0xFF000000)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: SizedBox(
                          width: 160,
                          height: 44,
                          child: ElevatedButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const EditProfilePage()),
                            ),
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
                      // 🔹 Roles Section
                      const SizedBox(height: 24),
                      const Text(
                        'Roles',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF000000),
                        ),
                      ),
                      const SizedBox(height: 12),

// 🔹 Volunteer Role
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: const [
                              Icon(Icons.flutter_dash, color: Color(0xFF429FF2)), // 🐦 ممكن تغيرها لاحقاً لأيقونة الطائر
                              SizedBox(width: 8),
                              Text(
                                'Volunteer',
                                style: TextStyle(fontSize: 16, color: Color(0xFF000000)),
                              ),
                            ],
                          ),
                          Switch(
                            value: true, // حالياً ثابت
                            onChanged: null, // ما فيه منطق، بس شكل
                            activeColor: Color(0xFF429FF2),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

// 🔹 Pet Sitter Role
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: const [
                              Icon(Icons.pets, color: Color(0xFF429FF2)), // 🐱
                              SizedBox(width: 8),
                              Text(
                                'Pet Sitter',
                                style: TextStyle(fontSize: 16, color: Color(0xFF000000)),
                              ),
                            ],
                          ),
                          Switch(
                            value: true, // حالياً ثابت
                            onChanged: null,
                            activeColor: Color(0xFF429FF2),
                          ),
                        ],
                      ),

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
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          mainAxisExtent: 300, // زودنا شوي لأننا أضفنا زر
                        ),
                        itemCount: _userPets.length,
                        itemBuilder: (_, i) {
                          final pet = _userPets[i];
                          return Stack(
                            children: [
                              PetCard(
                                pet: pet,
                                bgColor: const Color(0xFFC2EBFF),
                                onTap: () {}, // ممكن تحطه يفتح صفحة تفاصيل pet
                              ),
                              Positioned(
                                top: 8,
                                right: 8,
                                child: IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () async {
                                    final confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text('Delete Pet'),
                                        content: const Text('Are you sure you want to delete this pet?'),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx, false),
                                            child: const Text('Cancel'),
                                          ),
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx, true),
                                            child: const Text('Delete', style: TextStyle(color: Colors.red)),
                                          ),
                                        ],
                                      ),
                                    );

                                    if (confirm == true) {
                                      try {
                                        await _repo.deletePet(pet.id); // 🧨 استخدم الميثود الجديد
                                        setState(() {
                                          _userPets.removeAt(i);
                                        });
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('Pet deleted successfully'),
                                            backgroundColor: Colors.green,
                                          ),
                                        );
                                      } catch (e) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('Error deleting pet: $e'),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                    }
                                  },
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
