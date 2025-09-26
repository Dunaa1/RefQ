// Add imports if not present
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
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
  String? _pickedImageBase64; // 🔹 base64 string
  bool _isSaving = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final user = context.read<UserProfileController>().currentUser;
    _nameController = TextEditingController(text: user?.name ?? "");
    _pickedImageBase64 = user?.profilePhotoBase64; // Load existing
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked != null) {
      final bytes = await File(picked.path).readAsBytes();
      setState(() {
        _pickedImageBase64 = base64Encode(bytes); // Convert to Base64
      });
    }
  }

  void _removeImage() {
    setState(() {
      _pickedImageBase64 = null; // Remove image
    });
  }

  Future<void> _saveChanges() async {
    final controller = context.read<UserProfileController>();
    final userId = controller.currentUser?.id;
    if (userId == null) return;

    setState(() {
      _isSaving = true;
    });

    await controller.updateUser(userId, {
      "name": _nameController.text,
      "profile_photo": _pickedImageBase64 ?? "", // Save empty if removed
    });

    setState(() {
      _isSaving = false;
    });

    Navigator.pop(context);
  }

  Widget _buildProfileImage() {
    if (_pickedImageBase64 != null && _pickedImageBase64!.isNotEmpty) {
      try {
        Uint8List bytes = base64Decode(_pickedImageBase64!);
        return ClipOval(
          child: Image.memory(
            bytes,
            fit: BoxFit.cover,
            width: 140,
            height: 140,
          ),
        );
      } catch (_) {
        return const Icon(Icons.person, size: 80, color: Colors.black);
      }
    }
    return const Icon(Icons.person, size: 80, color: Colors.black);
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
