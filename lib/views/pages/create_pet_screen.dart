import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:refq_app/views/pages/pet_validators.dart';
import 'package:refq_app/data/theme_colors.dart';
import 'package:refq_app/views/pages/pets_repository.dart';
import 'package:refq_app/views/pages/pet_form_controller.dart';
import 'package:refq_app/views/pages/photo_picker_widget.dart';

class CreatePetScreen extends StatelessWidget {
  const CreatePetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PetFormController(PetsRepository()),
      child: const _CreatePetView(),
    );
  }
}

class _CreatePetView extends StatefulWidget {
  const _CreatePetView();

  @override
  State<_CreatePetView> createState() => _CreatePetViewState();
}

class _CreatePetViewState extends State<_CreatePetView> {
  final formKey = GlobalKey<FormState>();

  late final TextEditingController nameController;
  late final TextEditingController ageController;
  late final TextEditingController weightController;

  @override
  void initState() {
    super.initState();
    final c = context.read<PetFormController>();
    nameController = TextEditingController(text: c.name);
    ageController = TextEditingController(text: c.ageMonths);
    weightController = TextEditingController(text: c.weight);
  }

  @override
  void dispose() {
    nameController.dispose();
    ageController.dispose();
    weightController.dispose();
    super.dispose();
  }

  void savePet(BuildContext context, PetFormController c) async {
    final ok = formKey.currentState?.validate() ?? false;
    if (!ok) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please fix the highlighted fields'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    final id = await context.read<PetFormController>().save();
    if (id != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pet profile created'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pop(true);
    } else if (c.errors.isNotEmpty && context.mounted) {
      final msg = c.errors.values.first;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<PetFormController>();

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Colors.black26),
    );

    return Scaffold(
      backgroundColor: ThemeColors.lighterBlue,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Create Pet',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              right: -80,
              bottom: -40,
              child: Container(
                width: 240,
                height: 240,
                decoration: const BoxDecoration(
                  color: ThemeColors.lighterBlue,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Container(
                decoration: BoxDecoration(
                  color: ThemeColors.lighterBlue,
                  borderRadius: BorderRadius.circular(28),
                ),
                padding: const EdgeInsets.all(18),
                child: Container(
                  decoration: BoxDecoration(
                    color: ThemeColors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                  child: AutofillGroup(
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        inputDecorationTheme: InputDecorationTheme(
                          border: inputBorder,
                          enabledBorder: inputBorder,
                          focusedBorder: inputBorder.copyWith(
                            borderSide: const BorderSide(
                                color: ThemeColors.primaryBlue),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                      ),
                      child: Form(
                        key: formKey,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Pet Name
                            _Field(
                              label: 'Pet Name *',
                              error: c.errors['name'],
                              child: TextFormField(
                                controller: nameController,
                                onChanged: c.updateName,
                                textInputAction: TextInputAction.next,
                                decoration:
                                const InputDecoration(hintText: ''),
                                validator: PetValidators.validateName,
                              ),
                            ),

                            // Species + Breed
                            Row(
                              children: [
                                Expanded(
                                  child: _Field(
                                    label: 'Species *',
                                    error: c.errors['species'],
                                    child: StreamBuilder<QuerySnapshot>(
                                      stream: FirebaseFirestore.instance
                                          .collection('type')
                                          .snapshots(),
                                      builder: (context, snapshot) {
                                        if (snapshot.connectionState ==
                                            ConnectionState.waiting) {
                                          return const Center(
                                              child:
                                              CircularProgressIndicator());
                                        }
                                        if (snapshot.hasError) {
                                          return const Text(
                                              'Error loading species');
                                        }
                                        if (!snapshot.hasData ||
                                            snapshot.data!.docs.isEmpty) {
                                          return const Text(
                                              'No species found');
                                        }

                                        final speciesList = snapshot
                                            .data!.docs
                                            .map((doc) {
                                          final data = doc.data()
                                          as Map<String, dynamic>;
                                          return data['species']
                                              ?.toString() ??
                                              '';
                                        })
                                            .where((s) => s.isNotEmpty)
                                            .toList();

                                        return DropdownButtonFormField<
                                            String>(
                                          isExpanded: true,
                                          value: (c.species != null &&
                                              c.species!.isNotEmpty)
                                              ? c.species
                                              : null,
                                          onChanged: (value) =>
                                              c.updateSpecies(value ?? ''),
                                          decoration: const InputDecoration(
                                            hintText: 'Select species',
                                            border: OutlineInputBorder(),
                                          ),
                                          items: speciesList
                                              .map((species) {
                                            return DropdownMenuItem<String>(
                                              value: species,
                                              child: Text(species),
                                            );
                                          }).toList(),
                                          validator: (v) {
                                            if (v == null || v.isEmpty) {
                                              return 'Species is required';
                                            }
                                            return null;
                                          },
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _Field(
                                    label: 'Breed',
                                    error: c.errors['breed'],
                                    child: TextFormField(
                                      initialValue: c.breed,
                                      onChanged: c.updateBreed,
                                      textInputAction:
                                      TextInputAction.next,
                                      decoration: const InputDecoration(
                                          hintText: ''),
                                      validator:
                                      PetValidators.validateBreed,

                                      inputFormatters: [
                                        FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\s-]')),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            // Gender
                            _Field(
                              label: 'Gender *',
                              error: c.errors['gender'],
                              child: DropdownButtonFormField<String>(
                                value: (c.gender != null &&
                                    c.gender!.isNotEmpty)
                                    ? c.gender
                                    : null,
                                onChanged: (value) =>
                                    c.updateGender(value ?? ''),
                                decoration: const InputDecoration(
                                  hintText: 'Select gender',
                                  border: OutlineInputBorder(),
                                ),
                                items: const [
                                  'Male',
                                  'Female',
                                  'Unknown'
                                ].map((gender) {
                                  return DropdownMenuItem<String>(
                                    value: gender,
                                    child: Text(gender),
                                  );
                                }).toList(),
                                validator: (v) {
                                  if (v == null || v.isEmpty) {
                                    return 'Gender is required';
                                  }
                                  return null;
                                },
                              ),
                            ),

                            // Age + Weight
                            Row(
                              children: [
                                Expanded(
                                  child: _Field(
                                    label: 'Age (months) *',
                                    error: c.errors['age'],
                                    child: TextFormField(
                                      controller: ageController,
                                      onChanged: c.updateAgeMonths,
                                      keyboardType: const TextInputType
                                          .numberWithOptions(decimal: true),
                                      inputFormatters: [
                                        FilteringTextInputFormatter.allow(
                                          RegExp(r'^\d*\.?\d*$'),
                                        ),
                                      ],
                                      decoration: const InputDecoration(
                                          hintText: 'e.g., 0.5, 3, 12.75'),
                                      validator: PetValidators
                                          .validateAgeMonths,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _Field(
                                    label: 'Weight (kg)',
                                    child: TextFormField(
                                      controller: weightController,
                                      onChanged: c.updateWeight,
                                      keyboardType: const TextInputType
                                          .numberWithOptions(decimal: true),
                                      decoration: const InputDecoration(
                                          hintText: 'e.g., 4.5'),
                                      validator:
                                      PetValidators.validateWeight,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            // Medical Info
                            _Field(
                              label: 'Medical Information',
                              error: c.errors['medicalInfo'],
                              child: TextFormField(
                                initialValue: c.medicalInfo,
                                onChanged: c.updateMedicalInfo,
                                maxLines: 2,
                                maxLength: 500,
                                decoration: const InputDecoration(
                                    hintText: ''),
                                validator:
                                PetValidators.validateMedicalInfo,
                              ),
                            ),

                            // Photo Picker
                            _Field(
                              label: 'Pet Photo',
                              child: SizedBox(
                                height: 80,
                                child: PhotoPickerWidget(
                                  imageUrl: c.imageUrl,
                                  onImageUrlChanged: c.updateImageUrl,
                                  borderColor: Colors.black26,
                                ),
                              ),
                            ),

                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                const Text(
                                  'Add',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: ThemeColors.babyBlue,
                                    shape: const CircleBorder(),
                                    padding: const EdgeInsets.all(12),
                                    elevation: 0,
                                  ),
                                  onPressed: !c.isSaving
                                      ? () => savePet(context, c)
                                      : null,
                                  child: c.isSaving
                                      ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child:
                                    CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                      : const Icon(Icons.arrow_right_alt,
                                      size: 28, color: Colors.white),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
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
}

class _Field extends StatelessWidget {
  final String label;
  final String? error;
  final Widget child;

  const _Field({
    required this.label,
    this.error,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          child,
          if (error != null) ...[
            const SizedBox(height: 6),
            Text(
              error!,
              style: const TextStyle(color: ThemeColors.error),
            ),
          ]
        ],
      ),
    );
  }
}