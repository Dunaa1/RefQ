import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:refq_app/views/pages/pet.dart';

const kLightBlue = Color(0xFFC2EBFF);
const kBlue      = Color(0xFF64ADEF);
const kNavy      = Color(0xFF0C1B4D);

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

  final nameController    = TextEditingController();
  final breedController   = TextEditingController();
  final ageController     = TextEditingController();
  final weightController  = TextEditingController();
  final medicalController = TextEditingController();

  String? selectedSpecies;
  String? selectedGender;

  File? pickedImage;

  // Errors for inline validation
  Map<String, String?> errors = {};

  EditPetController(this.pet, {this.currentUserId}) {
    _init();
  }

  void _init() async {
    nameController.text    = pet.name;
    breedController.text   = pet.breed;
    ageController.text     = pet.age.toString();
    weightController.text  = pet.weight.toString();
    medicalController.text = pet.medicalInfo;

    selectedSpecies = pet.species;
    selectedGender  = pet.gender;

    // Load species dynamically
    final snapshot = await FirebaseFirestore.instance.collection('pets').get();
    final speciesSet = <String>{};
    for (var doc in snapshot.docs) {
      final data = doc.data();
      final s = (data['species'] as String?)?.trim();
      if (s != null && s.isNotEmpty) speciesSet.add(s);
    }
    speciesList    = speciesSet.toList()..sort((a,b)=>a.toLowerCase().compareTo(b.toLowerCase()));
    loadingSpecies = false;
    notifyListeners();
  }

  void toggleEdit() {
    isEditing = !isEditing;
    notifyListeners();
  }

  Future<void> pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      pickedImage = File(picked.path);
      notifyListeners();
    }
  }

  // ---------------- Validation Methods ----------------
  void updateName(String value) {
    nameController.text = value;
    if (value.trim().isEmpty) {
      errors['name'] = 'Name is required';
    } else {
      errors['name'] = null;
    }
    notifyListeners();
  }

  void updateAge(String value) {
    ageController.text = value;
    final age = double.tryParse(value);
    if (value.trim().isEmpty) {
      errors['age'] = 'Age is required';
    } else if (age == null || age < 0) {
      errors['age'] = 'Enter a valid non-negative number';
    } else {
      errors['age'] = null;
    }
    notifyListeners();
  }

  void updateWeight(String value) {
    weightController.text = value;
    final w = double.tryParse(value);
    if (value.trim().isEmpty) {
      errors['weight'] = 'Weight is required';
    } else if (w == null || w <= 0) {
      errors['weight'] = 'Enter a valid positive number';
    } else {
      errors['weight'] = null;
    }
    notifyListeners();
  }

  void updateBreed(String value) {
    breedController.text = value;
    // Optional field, no required validation
    errors['breed'] = null;
    notifyListeners();
  }

  void updateMedical(String value) {
    medicalController.text = value;
    errors['medical'] = null; // optional
    notifyListeners();
  }

  bool get isValid {
    return (errors.values.where((e) => e != null).isEmpty) &&
        nameController.text.trim().isNotEmpty &&
        selectedSpecies != null &&
        selectedGender != null &&
        ageController.text.trim().isNotEmpty &&
        weightController.text.trim().isNotEmpty;
  }

  // ---------------- Save Method ----------------
  Future<void> save() async {
    if (!isValid) return;

    String? imageUrl = pet.imageUrl;
    if (pickedImage != null) {
      final fileName = 'pets/${pet.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = FirebaseStorage.instance.ref().child(fileName);
      await ref.putFile(pickedImage!);
      imageUrl = await ref.getDownloadURL();
    }

    pet = pet.copyWith(
      name:        nameController.text.trim(),
      breed:       breedController.text.trim(),
      species:     selectedSpecies!.trim(),
      gender:      selectedGender!.trim(),
      age:         double.parse(ageController.text.trim()),
      weight:      double.parse(weightController.text.trim()),
      medicalInfo: medicalController.text.trim(),
      imageUrl:    imageUrl?.trim(),
    );

    toggleEdit();

    await FirebaseFirestore.instance.collection('pets').doc(pet.id).update({
      'name'       : pet.name,
      'breed'      : pet.breed,
      'species'    : pet.species,
      'gender'     : pet.gender,
      'age'        : pet.age,
      'weight'     : pet.weight,
      'medicalInfo': pet.medicalInfo,
      'imageUrl'   : pet.imageUrl,
    });
  }
}

// ---------------- View ----------------
class _EditPetView extends StatelessWidget {
  const _EditPetView();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<EditPetController>();
    final shortestSide = MediaQuery.of(context).size.shortestSide;
    final photoSize = (shortestSide * 0.68).clamp(280.0, 460.0);
    final sheetTop = MediaQuery.of(context).size.height * 0.60;

    return Scaffold(
      backgroundColor: kLightBlue,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: 12,
              left: 4,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: kNavy),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            Align(
              alignment: const Alignment(0, -0.62),
              child: GestureDetector(
                onTap: c.isEditing ? c.pickImage : null,
                child: _PetPhotoBox(
                  size: photoSize,
                  imageUrl: c.pet.imageUrl,
                  localImage: c.pickedImage,
                ),
              ),
            ),
            Positioned.fill(
              top: sheetTop,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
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
                                  // live validation before save
                                  c.updateName(c.nameController.text);
                                  c.updateAge(c.ageController.text);
                                  c.updateWeight(c.weightController.text);

                                  if (!c.isValid) return;

                                  await c.save();
                                } else {
                                  c.toggleEdit();
                                }
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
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
                              keyboardType: TextInputType.numberWithOptions(decimal: true),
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
                                if (v == null || v.isEmpty) {
                                  c.errors['species'] = 'Species is required';
                                } else {
                                  c.errors['species'] = null;
                                }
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
                                labelText: 'Breed',
                                errorText: c.errors['breed'],
                              ),
                              onChanged: c.updateBreed,
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              value: c.selectedGender,
                              items: const ['Male', 'Female', 'Unknown']
                                  .map((g) => DropdownMenuItem(
                                value: g,
                                child: Text(g),
                              ))
                                  .toList(),
                              onChanged: (v) {
                                c.selectedGender = v;
                                if (v == null || v.isEmpty) {
                                  c.errors['gender'] = 'Gender is required';
                                } else {
                                  c.errors['gender'] = null;
                                }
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
                              keyboardType: TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(
                                labelText: 'Weight (kg)',
                                errorText: c.errors['weight'],
                              ),
                              onChanged: c.updateWeight,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: c.medicalController,
                              maxLines: 4,
                              decoration: InputDecoration(
                                labelText: 'Medical Info',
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
                            _InfoPill(title: 'Age', value: '${c.pet.age} mo'),
                            _InfoPill(title: 'Gender', value: c.pet.gender),
                            _InfoPill(title: 'Weight', value: '${c.pet.weight}kg'),
                            _InfoPill(title: 'Species', value: c.pet.species),
                            _InfoPill(
                              title: 'Breed',
                              value: c.pet.breed.isEmpty ? '—' : c.pet.breed,
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        if (!c.isEditing && c.pet.medicalInfo.isNotEmpty)
                          Text(
                            c.pet.medicalInfo,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 16, height: 1.5),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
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

    // 🔹 إظهار لودينغ مؤقت أثناء الحذف
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      // حذف الصورة من Storage إذا كانت موجودة
      final raw = c.pet.imageUrl?.trim();
      if (raw != null && raw.isNotEmpty) {
        try {
          if (raw.startsWith('http') || raw.startsWith('gs://')) {
            await FirebaseStorage.instance.refFromURL(raw).delete();
          } else {
            await FirebaseStorage.instance.ref(raw).delete();
          }
        } catch (_) {}
      }

      // حذف pet من user/pets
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

      // حذف pet من مجموعة pets العامة
      await FirebaseFirestore.instance.collection('pets').doc(c.pet.id).delete();

      // إغلاق اللودينغ
      if (context.mounted) Navigator.pop(context);

      // 🔹 عرض Snackbar نجاح أنيق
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

      // إغلاق الصفحة والرجوع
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
  final Alignment alignment;

  const _PetPhotoBox({
    required this.size,
    this.imageUrl,
    this.localImage,
    this.alignment = Alignment.center,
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
          ? Image.file(localImage!, fit: BoxFit.cover, alignment: alignment)
          : (imageUrl != null && imageUrl!.trim().isNotEmpty
          ? Image.network(
        imageUrl!.trim(),
        fit: BoxFit.cover,
        alignment: alignment,
        filterQuality: FilterQuality.high,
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
