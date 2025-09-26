import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:refq_app/data/theme_colors.dart';
import 'package:refq_app/features/pets/data/repositories/pets_repository.dart';
import 'package:refq_app/features/pets/presentation/controllers/pet_form_controller.dart';
import 'package:refq_app/features/pets/presentation/widgets/photo_picker_widget.dart';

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

class _CreatePetView extends StatelessWidget {
  const _CreatePetView();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<PetFormController>();

    void _save() async {
      final id = await context.read<PetFormController>().save();
      if (id != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pet profile created')),
        );
        Navigator.of(context).pop(true);
      } else if (c.errors.isNotEmpty && context.mounted) {
        final msg = c.errors.values.first;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    }

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Colors.black26),
    );

    return Scaffold(
      backgroundColor: ThemeColors.lightGrey,
      body: SafeArea(
        child: Stack(
          children: [
            // Decorative bottom-right circle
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
                            borderSide: const BorderSide(color: ThemeColors.primaryBlue),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Field(
                            label: 'pet Name',
                            error: c.errors['name'],
                            child: TextFormField(
                              initialValue: c.name,
                              onChanged: c.updateName,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(hintText: ''),
                            ),
                          ),
                          _Field(
                            label: 'Species',
                            error: c.errors['species'],
                            child: _SpeciesChips(
                              value: c.species,
                              onSelect: c.updateSpecies,
                            ),
                          ),
                          _Field(
                            label: 'Breed',
                            error: c.errors['breed'],
                            child: TextFormField(
                              initialValue: c.breed,
                              onChanged: c.updateBreed,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(hintText: ''),
                            ),
                          ),
                          _Field(
                            label: 'Gender',
                            error: c.errors['gender'],
                            child: _GenderChips(
                              value: c.gender,
                              onSelect: c.updateGender,
                            ),
                          ),
                          _Field(
                            label: 'Age(years)',
                            error: c.errors['age'],
                            child: TextFormField(
                              initialValue: c.ageYears,
                              onChanged: c.updateAgeYears,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(hintText: ''),
                            ),
                          ),
                          _Field(
                            label: 'Weight(kg)',
                            error: c.errors['weight'],
                            child: TextFormField(
                              initialValue: c.weight,
                              onChanged: c.updateWeight,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(hintText: ''),
                            ),
                          ),
                          _Field(
                            label: 'Medical Information',
                            error: c.errors['medicalInfo'],
                            child: TextFormField(
                              initialValue: c.medicalInfo,
                              onChanged: c.updateMedicalInfo,
                              maxLines: 4,
                              maxLength: 500,
                              decoration: const InputDecoration(hintText: ''),
                            ),
                          ),
                          _Field(
                            label: 'Ped Photo(Optional)',
                            child: PhotoPickerWidget(
                              photo: c.photo,
                              onPhotoChanged: c.updatePhoto,
                              borderColor: Colors.black26,
                              title: ' ',
                            ),
                          ),

                          const SizedBox(height: 8),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                'add',
                                style: const TextStyle(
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
                                onPressed: (!c.isSaving && c.isValid) ? _save : null,
                                child: c.isSaving
                                    ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                                    : const Icon(Icons.arrow_right_alt, size: 28, color: Colors.white),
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
  const _Field({required this.label, this.error, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black)),
        const SizedBox(height: 8),
        child,
        if (error != null) ...[
          const SizedBox(height: 6),
          const Text('', style: TextStyle(color: ThemeColors.error)),
        ]
      ]),
    );
  }
}

class _SpeciesChips extends StatelessWidget {
  final String? value;
  final ValueChanged<String> onSelect;
  const _SpeciesChips({required this.value, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final common = [
      'cat','dog','bird','fish','rabbit','hamster','guinea_pig','turtle','snake','lizard','horse','goat','sheep','chicken','duck','other'
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Species *', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: common
              .map((s) => FilterChip(
            label: Text(_titleCase(s.replaceAll('_', ' '))),
            selected: value == s,
            onSelected: (_) => onSelect(s),
          ))
              .toList(),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  String _titleCase(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

class _GenderChips extends StatelessWidget {
  final String? value;
  final ValueChanged<String> onSelect;
  const _GenderChips({required this.value, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final genders = ['Male','Female','Unknown'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Gender *', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: genders
              .map((g) => ChoiceChip(
            label: Text(g),
            selected: value == g,
            onSelected: (_) => onSelect(g),
          ))
              .toList(),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
