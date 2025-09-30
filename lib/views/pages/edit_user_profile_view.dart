// Add imports if not present
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:refq_app/views/pages/user_profile_controller.dart';
import 'package:refq_app/views/pages/custom_top_bar.dart';
import 'package:refq_app/views/pages/user_profile_model.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late TextEditingController _nameController;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  File? _pickedImageFile;
  bool _removeProfileImage = false;
  bool _isSaving = false;
  bool _isVolunteer = false;
  bool _isPetSitter = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final user = context.read<UserProfileController>().currentUser;
    _nameController = TextEditingController(text: user?.name ?? "");
    _pickedImageFile = null;
    _isVolunteer = user?.isVolunteer ?? false;
    _isPetSitter = user?.isPetSitter ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // ✅ تم التعديل هنا لإضافة الكاميرا والمعرض والإزالة
  Future<void> _pickImage() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Color(0xFF0C1B4D)),
                title: const Text('Take Photo'),
                onTap: () async {
                  Navigator.pop(context);
                  final picked = await _picker.pickImage(
                    source: ImageSource.camera,
                    imageQuality: 75,
                  );
                  if (picked != null) {
                    setState(() {
                      _pickedImageFile = File(picked.path);
                      _removeProfileImage = false;
                    });
                  }
                },
              ),
              ListTile(
                leading:
                const Icon(Icons.photo_library, color: Color(0xFF0C1B4D)),
                title: const Text('Choose from Gallery'),
                onTap: () async {
                  Navigator.pop(context);
                  final picked = await _picker.pickImage(
                    source: ImageSource.gallery,
                    imageQuality: 75,
                  );
                  if (picked != null) {
                    setState(() {
                      _pickedImageFile = File(picked.path);
                      _removeProfileImage = false;
                    });
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('Remove Current Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _removeImage();
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.close, color: Colors.grey),
                title: const Text('Cancel'),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        );
      },
    );
  }

  void _removeImage() {
    setState(() {
      _pickedImageFile = null;
      _removeProfileImage = true;
    });
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return; // ✅ تحقق من الاسم

    final controller = context.read<UserProfileController>();
    final userId = controller.currentUser?.id;
    if (userId == null) return;

    setState(() => _isSaving = true);

    try {
      String? photoUrl = controller.currentUser?.photoUrl;

      if (_pickedImageFile != null) {
        photoUrl =
        await controller.uploadProfilePicture(userId, _pickedImageFile!);
      }

      if (_removeProfileImage) {
        photoUrl = "";
      }

      await controller.updateUser(userId, {
        "name": _nameController.text.trim(),
        "profile_photo": photoUrl ?? "",
        "is_volunteer": _isVolunteer,
        "is_pet_sitter": _isPetSitter,
      });

      if (mounted) Navigator.pop(context, true);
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

    if (_removeProfileImage) {
      return const Icon(Icons.person, size: 80, color: Colors.black);
    }

    if (_pickedImageFile != null) {
      return ClipOval(
        child: Image.file(
          _pickedImageFile!,
          fit: BoxFit.cover,
          width: 140,
          height: 140,
        ),
      );
    }

    if (user?.photoUrl != null && user!.photoUrl!.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          user.photoUrl!,
          fit: BoxFit.cover,
          width: 140,
          height: 140,
        ),
      );
    }

    return const Icon(Icons.person, size: 80, color: Colors.black);
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<UserProfileController>();
    final user = controller.currentUser;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const CustomTopBar(title: "Edit Profile"),
          Expanded(
            child: controller.isLoading || user == null
                ? const Center(
              child:
              CircularProgressIndicator(color: Color(0xFF0C1B4D)),
            )
                : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                  horizontal: 24.0, vertical: 16.0),
              child: _buildForm(user),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm(UserProfileModel user) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 🔹 سهم الرجوع
          Padding(
            padding: const EdgeInsets.only(top: 16, left: 8),
            child: IconButton(
              icon: const Icon(Icons.arrow_back,
                  color: Color(0xFF0C1B4D), size: 28),
              onPressed: () => Navigator.pop(context),
            ),
          ),

          const SizedBox(height: 16),

          // 🔹 الصورة الرمزية
          Center(
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                Container(
                  width: 140,
                  height: 140,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFF6C12F),
                  ),
                  child: _buildProfileImage(),
                ),
                IconButton(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.camera_alt, color: Colors.white),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // 🔹 حقل الاسم مع Validator
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: "Name",
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter your name';
              }
              return null;
            },
            autovalidateMode: AutovalidateMode.onUserInteraction,
          ),

          const SizedBox(height: 48),

          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              "Roles",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Volunteer', style: TextStyle(fontSize: 16)),
              Switch(
                value: _isVolunteer,
                onChanged: (val) => setState(() => _isVolunteer = val),
                activeColor: const Color(0xFF429FF2),
              ),
            ],
          ),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Pet Sitter', style: TextStyle(fontSize: 16)),
              Switch(
                value: _isPetSitter,
                onChanged: (val) => setState(() => _isPetSitter = val),
                activeColor: const Color(0xFF429FF2),
              ),
            ],
          ),

          const SizedBox(height: 32),

          Center(
            child: SizedBox(
              width: 160,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveChanges,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0C1B4D),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isSaving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                  'Save',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w500),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
