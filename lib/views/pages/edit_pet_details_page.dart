import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:refq_app/views/pages/pet.dart';

const kLightBlue = Color(0xFFC2EBFF);
const kBlue = Color(0xFF64ADEF);
const kNavy = Color(0xFF0C1B4D);

class EditPetDetailsPage extends StatelessWidget {
  final Pet pet;
  final String? currentUserId;

  const EditPetDetailsPage({
    super.key,
    required this.pet,
    this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => EditPetController(pet, currentUserId: currentUserId),
      child: const _EditPetView(),
    );
  }
}

// ---------------- Controller ----------------
class EditPetController extends ChangeNotifier {
  Pet pet;
  bool isEditing = false;
  final String? currentUserId;

  List<String> speciesList = [];
  bool loadingSpecies = true;

  final nameController = TextEditingController();
  final breedController = TextEditingController();
  final ageController = TextEditingController();
  final weightController = TextEditingController();
  final medicalController = TextEditingController();

  String? selectedSpecies;
  String? selectedGender;

  File? pickedImage;

  // Errors for inline validation
  Map<String, String?> errors = {};

  EditPetController(this.pet, {this.currentUserId}) {
    _init();
  }

  Future<void> _init() async {
    nameController.text = pet.name;
    breedController.text = pet.breed;
    ageController.text = pet.age.toString();
    weightController.text = pet.weight.toString();
    medicalController.text = pet.medicalInfo;

    selectedSpecies = pet.species;
    selectedGender = pet.gender;

    try {
      final snapshot =
      await FirebaseFirestore.instance.collection('type').get();
      final speciesSet = <String>{};
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final s = (data['species'] as String?)?.trim();
        if (s != null && s.isNotEmpty) speciesSet.add(s);
      }
      speciesList = speciesSet.toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    } catch (_) {
      speciesList = [];
    } finally {
      loadingSpecies = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    breedController.dispose();
    ageController.dispose();
    weightController.dispose();
    medicalController.dispose();
    super.dispose();
  }

  void toggleEdit() {
    isEditing = !isEditing;
    notifyListeners();
  }

  Future<void> pickImage({bool fromCamera = false}) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (picked != null) {
        pickedImage = File(picked.path);
        notifyListeners();
      }
    } catch (e) {
      // ignore errors
    }
  }

  /// Removes any picked image and deletes from Firebase Storage if exists.
  Future<void> removeImage() async {
    final url = pet.imageUrl;
    if (url.isNotEmpty) {
      try {
        await FirebaseStorage.instance.refFromURL(url).delete();
      } catch (_) {}
    }
    pickedImage = null;
    pet = pet.copyWith(imageUrl: "");
    notifyListeners();
  }

  // ---------------- Validation Methods ----------------
  void updateName(String value) {
    nameController.text = value;
    errors['name'] = value.trim().isEmpty ? 'Name is required' : null;
    notifyListeners();
  }

  void updateAge(String value) {
    ageController.text = value;
    final age = double.tryParse(value);
    if (value.trim().isEmpty) {
      errors['age'] = 'Age is required';
    } else if (age == null || age <= 0) {
      errors['age'] = 'Enter a valid number (eg. 0.5 mo)';
    } else {
      errors['age'] = null;
    }
    notifyListeners();
  }

  void updateWeight(String value) {
    weightController.text = value;
    if (value.trim().isEmpty) {
      errors['weight'] = null; // Weight is optional
    } else {
      final w = double.tryParse(value);
      if (w == null || w < 0) {
        errors['weight'] = 'Enter a valid number';
      } else {
        errors['weight'] = null;
      }
    }
    notifyListeners();
  }

  void updateBreed(String value) {
    breedController.text = value;

    // Breed is now optional - no error if empty
    if (value.trim().isEmpty) {
      errors['breed'] = null;
      notifyListeners();
      return;
    }

    // Regex: must start with a letter, then can have letters, dashes, or spaces
    final regex = RegExp(r'^[A-Za-z][A-Za-z\s-]*$');

    if (regex.hasMatch(value)) {
      errors['breed'] = null;
    } else {
      errors['breed'] = 'Only letters and spaces are allowed';
    }

    notifyListeners();
  }

  void updateMedical(String value) {
    medicalController.text = value;
    errors['medical'] = null;
    notifyListeners();
  }

  bool get isValid {
    return (errors.values.where((e) => e != null).isEmpty) &&
        nameController.text.trim().isNotEmpty &&
        selectedSpecies != null &&
        selectedGender != null &&
        ageController.text.trim().isNotEmpty;
  }

  // ---------------- Save Method ----------------
  Future<void> save() async {
    if (!isValid) return;

    String? imageUrl = pet.imageUrl;

    if (pickedImage != null) {
      final fileName =
          'pets/${pet.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = FirebaseStorage.instance.ref().child(fileName);
      await ref.putFile(pickedImage!);
      imageUrl = await ref.getDownloadURL();
    } else {
      if (pet.imageUrl.isEmpty) {
        imageUrl = null;
      }
    }

    pet = pet.copyWith(
      name: nameController.text.trim(),
      breed: breedController.text.trim(), // Can be empty now
      species: selectedSpecies?.trim() ?? '',
      gender: selectedGender?.trim() ?? '',
      age: double.tryParse(ageController.text.trim()) ?? pet.age,
      weight: weightController.text.trim().isEmpty
          ? 0
          : (double.tryParse(weightController.text.trim()) ?? 0),
      medicalInfo: medicalController.text.trim(),
      imageUrl: imageUrl?.trim(),
    );

    toggleEdit();

    await FirebaseFirestore.instance.collection('pets').doc(pet.id).update({
      'name': pet.name,
      'breed': pet.breed,
      'species': pet.species,
      'gender': pet.gender,
      'age': pet.age,
      'weight': pet.weight,
      'medicalInfo': pet.medicalInfo,
      'imageUrl': pet.imageUrl,
    });
  }
}

// ---------------- View ----------------
class _EditPetView extends StatefulWidget {
  const _EditPetView();

  @override
  State<_EditPetView> createState() => _EditPetViewState();
}

class _EditPetViewState extends State<_EditPetView> {
  final _sheetController = DraggableScrollableController();

  @override
  void dispose() {
    _sheetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<EditPetController>();

    return Scaffold(
      backgroundColor: kLightBlue,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final shortestSide = constraints.biggest.shortestSide;

            // Dynamic photo size - smaller in edit mode
            final photoSize = c.isEditing
                ? (shortestSide * 0.40).clamp(150.0, 250.0)
                : (shortestSide * 0.68).clamp(260.0, 460.0);

            return Stack(
              children: [
                // Back button
                Positioned(
                  top: 12,
                  left: 4,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: kNavy),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),

                // Photo with animated positioning
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  top: c.isEditing ? 50 : null,
                  bottom: c.isEditing ? null : constraints.maxHeight * 0.52,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                      width: photoSize,
                      height: photoSize,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          _PetPhotoBox(
                            size: photoSize,
                            imageUrl: c.pet.imageUrl,
                            localImage: c.pickedImage,
                          ),
                          if (c.isEditing)
                            Positioned(
                              bottom: 8,
                              right: 8,
                              child: Material(
                                elevation: 6,
                                borderRadius: BorderRadius.circular(8),
                                color: kBlue,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () async {
                                    final source =
                                    await showModalBottomSheet<ImageSource?>(
                                      context: context,
                                      builder: (_) => SafeArea(
                                        child: Wrap(
                                          children: [
                                            ListTile(
                                              leading: const Icon(Icons.photo),
                                              title: const Text("Pick from Gallery"),
                                              onTap: () => Navigator.pop(
                                                  context, ImageSource.gallery),
                                            ),
                                            ListTile(
                                              leading: const Icon(Icons.camera_alt),
                                              title: const Text("Take a Photo"),
                                              onTap: () => Navigator.pop(
                                                  context, ImageSource.camera),
                                            ),
                                            if (c.pickedImage != null ||
                                                (c.pet.imageUrl.isNotEmpty))
                                              ListTile(
                                                leading: const Icon(Icons.delete,
                                                    color: Colors.red),
                                                title: const Text("Remove Image"),
                                                onTap: () async {
                                                  Navigator.pop(context, null);
                                                  await c.removeImage();
                                                },
                                              ),
                                          ],
                                        ),
                                      ),
                                    );
                                    if (source != null) {
                                      await c.pickImage(
                                          fromCamera: source == ImageSource.camera);
                                    }
                                  },
                                  child: const Padding(
                                    padding: EdgeInsets.all(12.0),
                                    child: Icon(Icons.camera_alt,
                                        color: Colors.white, size: 20),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Draggable Bottom Sheet
                DraggableScrollableSheet(
                  controller: _sheetController,
                  initialChildSize: c.isEditing ? 0.72 : 0.46,
                  minChildSize: c.isEditing ? 0.68 : 0.42,
                  maxChildSize: 0.9,
                  builder: (context, scrollController) {
                    return Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(28),
                        ),
                      ),
                      child: Column(
                        children: [
                          // Drag handle
                          Container(
                            width: 42,
                            height: 4,
                            margin: const EdgeInsets.only(top: 12, bottom: 10),
                            decoration: BoxDecoration(
                              color: Colors.black12,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),

                          // Header with name and buttons
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      color: Colors.redAccent),
                                  tooltip: 'Remove pet',
                                  onPressed: () => _confirmAndDelete(context, c),
                                ),
                                Expanded(
                                  child: Text(
                                    c.pet.name,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w900,
                                      color: kNavy,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(
                                    c.isEditing ? Icons.check : Icons.edit,
                                    color: kBlue,
                                  ),
                                  onPressed: () async {
                                    if (c.isEditing) {
                                      c.updateName(c.nameController.text);
                                      c.updateAge(c.ageController.text);
                                      c.updateWeight(c.weightController.text);
                                      c.updateBreed(c.breedController.text);

                                      if (!c.isValid) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            behavior: SnackBarBehavior.floating,
                                            backgroundColor: Colors.red,
                                            content: Row(
                                              children: const [
                                                Icon(Icons.error_outline,
                                                    color: Colors.white),
                                                SizedBox(width: 8),
                                                Text(
                                                  'Please enter valid input',
                                                  style:
                                                  TextStyle(color: Colors.white),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                        return;
                                      }
                                      await c.save();

                                      // Animate sheet back to initial position
                                      if (_sheetController.isAttached) {
                                        _sheetController.animateTo(
                                          0.46,
                                          duration: const Duration(milliseconds: 300),
                                          curve: Curves.easeInOut,
                                        );
                                      }
                                    } else {
                                      c.toggleEdit();
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),

                          // Scrollable content
                          Expanded(
                            child: SingleChildScrollView(
                              controller: scrollController,
                              padding: EdgeInsets.only(
                                left: 20,
                                right: 20,
                                top: 18,
                                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  c.isEditing
                                      ? Column(
                                    children: [
                                      TextFormField(
                                        controller: c.nameController,
                                        decoration: InputDecoration(
                                          labelText: 'Name',
                                          errorText: c.errors['name'],
                                        ),
                                        onChanged: c.updateName,
                                      ),
                                      const SizedBox(height: 12),
                                      TextFormField(
                                        controller: c.ageController,
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        decoration: InputDecoration(
                                          labelText: 'Age (months)',
                                          errorText: c.errors['age'],
                                        ),
                                        onChanged: c.updateAge,
                                      ),
                                      const SizedBox(height: 12),
                                      c.loadingSpecies
                                          ? const CircularProgressIndicator()
                                          : DropdownButtonFormField<String>(
                                        value: c.selectedSpecies,
                                        items: c.speciesList
                                            .map((s) => DropdownMenuItem(
                                          value: s,
                                          child: Text(s),
                                        ))
                                            .toList(),
                                        onChanged: (v) {
                                          c.selectedSpecies = v;
                                          c.errors['species'] =
                                          (v == null || v.isEmpty)
                                              ? 'Species is required'
                                              : null;
                                          c.notifyListeners();
                                        },
                                        decoration: InputDecoration(
                                          labelText: 'Species',
                                          errorText: c.errors['species'],
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      TextFormField(
                                        controller: c.breedController,
                                        decoration: InputDecoration(
                                          labelText: 'Breed (Optional)',
                                          hintText: 'Optional',
                                          errorText: c.errors['breed'],
                                        ),
                                        onChanged: c.updateBreed,
                                      ),
                                      const SizedBox(height: 12),
                                      DropdownButtonFormField<String>(
                                        value: c.selectedGender,
                                        items: const [
                                          'Male',
                                          'Female',
                                          'Unknown'
                                        ]
                                            .map((g) => DropdownMenuItem(
                                          value: g,
                                          child: Text(g),
                                        ))
                                            .toList(),
                                        onChanged: (v) {
                                          c.selectedGender = v;
                                          c.errors['gender'] =
                                          (v == null || v.isEmpty)
                                              ? 'Gender is required'
                                              : null;
                                          c.notifyListeners();
                                        },
                                        decoration: InputDecoration(
                                          labelText: 'Gender',
                                          errorText: c.errors['gender'],
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      TextFormField(
                                        controller: c.weightController,
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        decoration: InputDecoration(
                                          labelText: 'Weight (kg)',
                                          hintText: 'Optional',
                                          errorText: c.errors['weight'],
                                        ),
                                        onChanged: c.updateWeight,
                                      ),
                                      const SizedBox(height: 12),
                                      TextFormField(
                                        controller: c.medicalController,
                                        maxLines: 4,
                                        decoration: InputDecoration(
                                          labelText: 'Medical Info (Optional)',
                                          hintText: 'Enter any medical conditions or notes',
                                          errorText: c.errors['medical'],
                                        ),
                                        onChanged: c.updateMedical,
                                      ),
                                    ],
                                  )
                                      : Wrap(
                                    alignment: WrapAlignment.center,
                                    spacing: 12,
                                    runSpacing: 12,
                                    children: [
                                      _InfoPill(
                                          title: 'Age',
                                          value: '${c.pet.age} mo'),
                                      _InfoPill(
                                          title: 'Gender', value: c.pet.gender),
                                      _InfoPill(
                                          title: 'Weight',
                                          value: c.pet.weight == 0
                                              ? '—'
                                              : '${c.pet.weight}kg'),
                                      _InfoPill(
                                          title: 'Species',
                                          value: c.pet.species),
                                      _InfoPill(
                                        title: 'Breed',
                                        value: c.pet.breed.isEmpty
                                            ? '—'
                                            : c.pet.breed,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 22),
                                  if (!c.isEditing) ...[
                                    const Text(
                                      'Medical Info',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: kNavy,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        letterSpacing: .3,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      c.pet.medicalInfo.isEmpty
                                          ? '—'
                                          : c.pet.medicalInfo,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        height: 1.5,
                                        color: kNavy,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _confirmAndDelete(BuildContext context, EditPetController c) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          "Remove Pet",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: Color(0xFF0C1B4D),
          ),
        ),
        content: const Text(
          "Are you sure you want to remove this pet? This action cannot be undone.",
          style: TextStyle(fontSize: 16, height: 1.4),
        ),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              "Cancel",
              style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0C1B4D),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              "Yes, Remove",
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final raw = c.pet.imageUrl.trim();
      if (raw.isNotEmpty) {
        try {
          if (raw.startsWith('http') || raw.startsWith('gs://')) {
            await FirebaseStorage.instance.refFromURL(raw).delete();
          } else {
            await FirebaseStorage.instance.ref(raw).delete();
          }
        } catch (_) {}
      }

      final uid = c.currentUserId;
      if (uid != null && uid.isNotEmpty) {
        try {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .collection('pets')
              .doc(c.pet.id)
              .delete();
        } catch (_) {}
      }

      await FirebaseFirestore.instance.collection('pets').doc(c.pet.id).delete();

      if (context.mounted) Navigator.pop(context);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: const [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Pet removed successfully!',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }

      if (context.mounted) Navigator.pop(context, true);
    } catch (e) {
      if (context.mounted) Navigator.pop(context);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to remove pet: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

// --------------- Widgets ---------------
class _InfoPill extends StatelessWidget {
  final String title;
  final String value;
  const _InfoPill({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: kLightBlue,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: kBlue,
              fontWeight: FontWeight.w700,
              fontSize: 12,
              letterSpacing: .2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: kNavy,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}

class _PetPhotoBox extends StatelessWidget {
  final double size;
  final String? imageUrl;
  final File? localImage;
  const _PetPhotoBox({
    required this.size,
    this.imageUrl,
    this.localImage,
  });

  @override
  Widget build(BuildContext context) {
    final border = BorderRadius.circular(36);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: border,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(color: Colors.black12, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: localImage != null
          ? Image.file(localImage!, fit: BoxFit.cover)
          : (imageUrl != null && imageUrl!.isNotEmpty
          ? Image.network(
        imageUrl!,
        fit: BoxFit.cover,
        loadingBuilder: (c, w, p) =>
        p == null ? w : const Center(child: CircularProgressIndicator()),
        errorBuilder: (c, e, s) => _placeholder(),
      )
          : _placeholder()),
    );
  }

  Widget _placeholder() {
    return Container(
      color: kLightBlue,
      alignment: Alignment.center,
      child: const Icon(Icons.pets, color: kBlue, size: 110),
    );
  }
}