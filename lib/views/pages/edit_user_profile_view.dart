import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:refq_app/views/pages/user_profile_controller.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late TextEditingController _nameController;
  late TextEditingController _photoController;

  @override
  void initState() {
    super.initState();
    final user = context.read<UserProfileController>().currentUser;
    _nameController = TextEditingController(text: user?.name ?? "");
    _photoController = TextEditingController(text: user?.photoUrl ?? "");
  }

  @override
  void dispose() {
    _nameController.dispose();
    _photoController.dispose();
    super.dispose();
  }

  void _saveChanges() async {
    final userId =
        context.read<UserProfileController>().currentUser?.id; // ensure ID is stored in model
    if (userId != null) {
      await context.read<UserProfileController>().updateUser(userId, {
        "name": _nameController.text,
        "photoUrl": _photoController.text,
      });
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Profile")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: "Name"),
            ),
            TextField(
              controller: _photoController,
              decoration: const InputDecoration(labelText: "Photo URL"),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _saveChanges,
              child: const Text("Save"),
            ),
          ],
        ),
      ),
    );
  }
}
