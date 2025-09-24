import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:refq_app/views/pages/user_profile_controller.dart';
import 'package:refq_app/views/pages/custom_top_bar.dart';
import 'package:refq_app/views/pages/custom_bottom_nav_bar.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Initialize controllers with current user data
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final controller = context.read<UserProfileController>();
      final user = controller.currentUser;
      if (user != null) {
        _nameController.text = user.name.isNotEmpty ? user.name : "YANCHUI";
        _emailController.text = user.email;
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void showCustomSnackBar(BuildContext context, String message,
      {bool isError = false, bool isSuccess = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline
                  : isSuccess
                  ? Icons.check_circle_outline
                  : Icons.info_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ],
        ),
        backgroundColor: isError
            ? Colors.red
            : isSuccess
            ? Colors.green
            : Colors.blue,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _saveChanges() async {
    String name = _nameController.text.trim();

    if (name.isEmpty) {
      showCustomSnackBar(context, "Please enter your name", isError: true);
      return;
    }

    final controller = context.read<UserProfileController>();
    final success = await controller.updateProfile(name: name);

    if (success) {
      showCustomSnackBar(context, "Profile updated successfully!", isSuccess: true);
      Navigator.pop(context, true);
    } else {
      showCustomSnackBar(context, "Failed to update profile", isError: true);
    }
  }

  Future<void> _changeProfilePicture() async {
    final controller = context.read<UserProfileController>();
    final photoUrl = await controller.changeProfilePicture();

    if (photoUrl != null) {
      showCustomSnackBar(context, "Profile picture updated!", isSuccess: true);
    }
  }

  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    bool readOnly = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Color(0xFF000000), // Black
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: const Color(0xFF000000), // Black border
              width: 1,
            ),
            color: readOnly ? Colors.grey[100] : Colors.white,
          ),
          child: TextField(
            controller: controller,
            readOnly: readOnly,
            style: TextStyle(
              fontSize: 16,
              color: readOnly ? Colors.grey[600] : const Color(0xFF000000),
            ),
            decoration: const InputDecoration(
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Consumer<UserProfileController>(
        builder: (context, controller, child) {
          final user = controller.currentUser;

          return Stack(
            children: [
              Column(
                children: [
                  // Custom Top Bar
                  const CustomTopBar(title: "Edit profile"),

                  // Main Content
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        children: [
                          const SizedBox(height: 20),

                          // Profile Picture Section
                          Column(
                            children: [
                              Container(
                                width: 120,
                                height: 120,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(0xFFF6C12F), // Yellow
                                ),
                                child: user?.photoUrl != null
                                    ? ClipOval(
                                  child: Image.network(
                                    user!.photoUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return const Icon(
                                        Icons.person,
                                        size: 70,
                                        color: Color(0xFF000000),
                                      );
                                    },
                                  ),
                                )
                                    : const Icon(
                                  Icons.person,
                                  size: 70,
                                  color: Color(0xFF000000), // Black
                                ),
                              ),
                              const SizedBox(height: 16),
                              GestureDetector(
                                onTap: _changeProfilePicture,
                                child: const Text(
                                  'Change Picture',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Color(0xFF000000),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 40),

                          // Input Fields
                          _buildInputField(
                            label: 'Username',
                            controller: _nameController,
                          ),

                          const SizedBox(height: 24),

                          _buildInputField(
                            label: 'Email',
                            controller: _emailController,
                            readOnly: true, // Email is read-only
                          ),

                          const SizedBox(height: 48),

                          // Buttons Row
                          Row(
                            children: [
                              // Save Changes Button
                              Expanded(
                                child: SizedBox(
                                  height: 48,
                                  child: ElevatedButton(
                                    onPressed: controller.isLoading ? null : _saveChanges,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF429FF2), // Blue
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: const Text(
                                      'Save Changes',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(width: 16),

                              // Cancel Button
                              Expanded(
                                child: SizedBox(
                                  height: 48,
                                  child: ElevatedButton(
                                    onPressed: controller.isLoading
                                        ? null
                                        : () => Navigator.pop(context),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF429FF2), // Blue
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: const Text(
                                      'Cancel',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Custom Bottom Navigation Bar
                  CustomBottomNavBar(),
                ],
              ),

              // Loading Overlay
              if (controller.isLoading)
                Container(
                  color: Colors.black.withOpacity(0.3),
                  child: const Center(
                    child: CircularProgressIndicator(color: Color(0xFF429FF2)),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
