import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class PhotoPickerWidget extends StatelessWidget {
  final File? photo;
  final ValueChanged<File?> onPhotoChanged;
  const PhotoPickerWidget({super.key, this.photo, required this.onPhotoChanged});

  Future<void> _pick() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1920,
      maxHeight: 1920,
      imageQuality: 85,
    );
    if (picked != null) {
      final f = File(picked.path);
      if (await f.length() > 3 * 1024 * 1024) {
        // تجاهل أو اعرض SnackBar لاحقًا
        return;
      }
      onPhotoChanged(f);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Photo (Optional)', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Container(
        height: 200,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: photo != null
            ? Stack(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(photo!, height: 200, width: double.infinity, fit: BoxFit.cover),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: CircleAvatar(
              backgroundColor: Colors.black54,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 18),
                onPressed: () => onPhotoChanged(null),
              ),
            ),
          )
        ])
            : InkWell(
          onTap: _pick,
          borderRadius: BorderRadius.circular(8),
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.add_a_photo, size: 40),
              const SizedBox(height: 8),
              Text('Tap to add photo', style: TextStyle(color: Colors.grey.shade700)),
              Text('Max 3MB, JPG/PNG', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 16),
    ]);
  }
}
