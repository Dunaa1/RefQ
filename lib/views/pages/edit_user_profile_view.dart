// Add imports if not present

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:refq_app/views/pages/user_profile_controller.dart';
import 'package:refq_app/views/pages/custom_top_bar.dart';


class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late TextEditingController _nameController;
  File? _pickedImageFile;
  bool _isSaving = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final user = context.read<UserProfileController>().currentUser;
    _nameController = TextEditingController(text: user?.name ?? "");
    _pickedImageFile = null; // Load existing
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
    );
    if (picked != null) {
      setState(() {
        _pickedImageFile = File(picked.path);
      });
    }
  }


  void _removeImage() {
    setState(() {
      _pickedImageFile  = null; // Remove image
    });
  }

  Future<void> _saveChanges() async {
    final controller = context.read<UserProfileController>();
    final userId = controller.currentUser?.id;
    if (userId == null) return;

    setState(() => _isSaving = true);

    try {
      String? photoUrl = controller.currentUser?.photoUrl;

      // إذا المستخدم اختار صورة جديدة، نرفعها
      if (_pickedImageFile != null) {
        photoUrl = await controller.uploadProfilePicture(userId, _pickedImageFile!);
      }

      // تحديث الاسم والرابط في Firestore
      await controller.updateUser(userId, {
        "name": _nameController.text,
        "profile_photo": photoUrl ?? "",
      });

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      debugPrint("Error saving changes: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Failed to save changes: $e"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }


  Widget _buildProfileImage() {
    final user = context.read<UserProfileController>().currentUser;

    if (_pickedImageFile != null) {
      return ClipOval(
        child: Image.file(
          _pickedImageFile!,
          fit: BoxFit.cover,
          width: 140,
          height: 140,
        ),
      );
    } else if (user?.photoUrl != null && user!.photoUrl!.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          user.photoUrl!,
          fit: BoxFit.cover,
          width: 140,
          height: 140,
        ),
      );
    } else {
      return const Icon(Icons.person, size: 80, color: Colors.black);
    }
  }


  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProfileController>().currentUser;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const CustomTopBar(title: "Edit Profile"),
          Expanded(
            child: user == null
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF429FF2)))
                : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Avatar with remove button
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          width: 140,
                          height: 140,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFFF6C12F),
                          ),
                          child: _buildProfileImage(),
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Remove button
                          IconButton(
                            onPressed: _removeImage,
                            icon: const Icon(Icons.close, color: Colors.red),
                          ),
                          // Pick new button
                          IconButton(
                            onPressed: _pickImage,
                            icon: const Icon(Icons.camera_alt, color: Colors.white),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),

                  // Name field
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: "Name",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 48),

                  // Save button
                  SizedBox(
                    width: 160,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveChanges,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF429FF2),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: _isSaving
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                        'Save',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}