import 'package:flutter/material.dart';
import 'package:refq_app/views/pages/select_pet_for_adop.dart';

class AddPetButton extends StatelessWidget {
  final String currentUserId;

  const AddPetButton({super.key, required this.currentUserId});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      child: Text('Add Pet'),
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SelectPetForAdop(currentUserId: currentUserId),
          ),
        );
      },
    );
  }
}
