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
  final String? currentUserId; // اختياري: لحذف من بروفايل المستخدم أيضاً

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

  EditPetController(this.pet, {this.currentUserId}) {
    _init();
  }

  void _init() async {
    nameController.text    = pet.name;
    breedController.text   = pet.breed;
    ageController.text     = (pet.age ~/ 12).toString(); // سنوات
    weightController.text  = pet.weight.toString();
    medicalController.text = pet.medicalInfo;

    selectedSpecies = pet.species;
    selectedGender  = pet.gender;

    // جلب الأنواع من مجموعة pets (بدّلها إذا عندك كوليكشن مخصص للأنواع)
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

  Future<void> save() async {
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
      species:     (selectedSpecies ?? pet.species).trim(),
      gender:      (selectedGender ?? pet.gender).trim(),
      age:         int.tryParse(ageController.text) != null
          ? int.parse(ageController.text) * 12
          : pet.age, // بالأشهر
      weight:      double.tryParse(weightController.text) ?? pet.weight,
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
            // رجوع
            Positioned(
              top: 12,
              left: 12,
              child: _roundIconButton(
                context,
                icon: Icons.arrow_back,
                onTap: () => Navigator.pop(context),
              ),
            ),

            // الصورة
            Align(
              alignment: const Alignment(0, -0.62),
              child: GestureDetector(
                onTap: c.isEditing ? c.pickImage : null,
                child: _PetPhotoBox(
                  size: photoSize,
                  imageUrl: c.pet.imageUrl,
                  localImage: c.pickedImage,
                  alignment: Alignment.topCenter,
                ),
              ),
            ),

            // الورقة السفلية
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
                        // ========= الحذف يسار — الاسم بالنص — التعديل يمين =========
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // حذف (يسار)
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                              tooltip: 'Remove pet',
                              onPressed: () => _confirmAndDelete(context, c),
                            ),

                            // الاسم في الوسط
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

                            // تعديل/حفظ (يمين)
                            IconButton(
                              icon: Icon(
                                c.isEditing ? Icons.check : Icons.edit,
                                color: kBlue,
                              ),
                              onPressed: () {
                                if (c.isEditing) {
                                  c.save();
                                } else {
                                  c.toggleEdit();
                                }
                              },
                            ),
                          ],
                        ),

                        const SizedBox(height: 6),

                        if (!c.isEditing)
                          Text(
                            'Age: ${_formatAgePretty(c.pet.age)}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 18, color: Colors.black87),
                          )
                        else
                          TextField(
                            controller: c.ageController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Age (years)'),
                          ),

                        const SizedBox(height: 18),

                        c.isEditing
                            ? Column(
                          children: [
                            TextField(
                              controller: c.nameController,
                              decoration: const InputDecoration(labelText: 'Name'),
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
                              onChanged: (v) => c.selectedSpecies = v,
                              decoration: const InputDecoration(labelText: 'Species'),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: c.breedController,
                              decoration: const InputDecoration(labelText: 'Breed'),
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
                              onChanged: (v) => c.selectedGender = v,
                              decoration: const InputDecoration(labelText: 'Gender'),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: c.weightController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'Weight (kg)'),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: c.medicalController,
                              maxLines: 4,
                              decoration: const InputDecoration(labelText: 'Medical Info'),
                            ),
                          ],
                        )
                            : Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            _InfoPill(title: 'Sex',     value: c.pet.gender),
                            _InfoPill(title: 'Weight',  value: '${c.pet.weight}kg'),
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

  static Widget _roundIconButton(
      BuildContext context, {
        required IconData icon,
        required VoidCallback onTap,
      }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.all(8.0),
          child: Icon(Icons.arrow_back, color: kNavy),
        ),
      ),
    );
  }

  static String _formatAgePretty(int months) {
    final y = months ~/ 12, m = months % 12;
    if (y > 0 && m == 0) return '$y yr';
    if (y > 0 && m > 0) return '$y yr $m mo';
    return '$m mo';
  }

  Future<void> _confirmAndDelete(BuildContext context, EditPetController c) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove pet?'),
        content: const Text(
          'This will remove the pet from your profile and database. This action cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (yes != true) return;

    // progress
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      // حذف الصورة من التخزين (لو نقدر نستنتج المرجع)
      final raw = c.pet.imageUrl?.trim();
      if (raw != null && raw.isNotEmpty) {
        try {
          if (raw.startsWith('http') || raw.startsWith('gs://')) {
            await FirebaseStorage.instance.refFromURL(raw).delete();
          } else {
            await FirebaseStorage.instance.ref(raw).delete();
          }
        } catch (_) {/* تجاهل فشل حذف الصورة */}
      }

      // حذف من بروفايل المستخدم (اختياري)
      final uid = c.currentUserId;
      if (uid != null && uid.isNotEmpty) {
        try {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .collection('pets')
              .doc(c.pet.id)
              .delete();
        } catch (_) {/* قد لا يوجد، تجاهل */}
      }

      // حذف المستند الرئيسي
      await FirebaseFirestore.instance.collection('pets').doc(c.pet.id).delete();

      // اغلق progress وارجع بنتيجة true -> الصفحة السابقة تحدّث فوراً
      if (context.mounted) {
        Navigator.pop(context);        // close progress
        Navigator.pop(context, true);  // close details -> result true
      }
    } catch (e) {
      if (context.mounted) Navigator.pop(context); // اغلق progress
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to remove pet: $e')),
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
