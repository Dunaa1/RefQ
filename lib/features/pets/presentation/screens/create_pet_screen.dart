import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/pet.dart';
import '../providers/pet_form_provider.dart';
import '../widgets/pet_form_field.dart';
import '../widgets/photo_picker_widget.dart';
import 'pet_details_screen.dart';

class CreatePetScreen extends ConsumerWidget {
  const CreatePetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(petFormProvider);
    final n = ref.read(petFormProvider.notifier);

    ref.listen<PetFormState>(petFormProvider, (prev, next) {
      if (next.errorMessage != null && !next.isSaving) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.errorMessage!), backgroundColor: Theme.of(context).colorScheme.error),
        );
      }
      if (next.isSuccess && !next.isSaving) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const PetDetailsScreen()));
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Pet Profile'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Stack(
        children: [
          // Decorative paw shapes background
          ..._buildPawDecorations(),

          Column(
            children: [
              Expanded(
                child: Container(
                  margin: const EdgeInsets.only(top: 20),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFFFFF), // SHEET_WHITE
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(32),
                      topRight: Radius.circular(32),
                    ),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),
                        PetFormField(
                          label: 'Name',
                          value: s.name,
                          errorText: s.errors['name'],
                          onChanged: n.updateName,
                          hintText: 'Enter pet name',
                          required: true,
                        ),
                        _speciesChips(context, s, n),
                        PetFormField(
                          label: 'Breed',
                          value: s.breed,
                          errorText: s.errors['breed'],
                          onChanged: n.updateBreed,
                          hintText: 'Enter breed (optional)',
                        ),
                        _genderChips(context, s, n),
                        PetFormField(
                          label: 'Age (years)',
                          value: s.age,
                          errorText: s.errors['age'],
                          onChanged: n.updateAge,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          hintText: 'e.g., 3.5',
                          required: true,
                        ),
                        PetFormField(
                          label: 'Weight (kg)',
                          value: s.weight,
                          errorText: s.errors['weight'],
                          onChanged: n.updateWeight,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          hintText: 'e.g., 4.2',
                          required: true,
                        ),
                        PetFormField(
                          label: 'Medical Information',
                          value: s.medicalInfo,
                          errorText: s.errors['medicalInfo'],
                          onChanged: n.updateMedicalInfo,
                          maxLines: 4,
                          maxLength: 500,
                          hintText: 'Vaccinations, allergies, conditions…',
                        ),
                        PhotoPickerWidget(photo: s.photo, onPhotoChanged: n.updatePhoto),
                        const SizedBox(height: 24), // Extra space for button
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                color: const Color(0xFFFFFFFF), // SHEET_WHITE
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: SizedBox(
                      height: 56,
                      width: double.infinity,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF69A7FF), Color(0xFF3198F4)], // GRADIENT_FROM to GRADIENT_TO
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: ElevatedButton(
                          onPressed: s.isValid && !s.isSaving ? () async => n.savePet() : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: s.isSaving
                              ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                              : const Text(
                            'Save Pet Profile',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildPawDecorations() {
    return [
      Positioned(
        top: 100,
        right: 30,
        child: Icon(
          Icons.pets,
          size: 60,
          color: const Color(0xFFA3E1FF).withOpacity(0.15), // PAW_BLUE with opacity
        ),
      ),
      Positioned(
        top: 250,
        left: 20,
        child: Icon(
          Icons.pets,
          size: 40,
          color: const Color(0xFFA3E1FF).withOpacity(0.15),
        ),
      ),
      Positioned(
        top: 400,
        right: 50,
        child: Icon(
          Icons.pets,
          size: 35,
          color: const Color(0xFFA3E1FF).withOpacity(0.15),
        ),
      ),
      Positioned(
        bottom: 200,
        left: 40,
        child: Icon(
          Icons.pets,
          size: 45,
          color: const Color(0xFFA3E1FF).withOpacity(0.15),
        ),
      ),
    ];
  }

  Widget _speciesChips(BuildContext context, PetFormState s, PetFormNotifier n) {
    final items = {
      PetSpecies.cat: 'Cat',
      PetSpecies.dog: 'Dog',
      PetSpecies.other: 'Other',
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('Species', style: Theme.of(context).textTheme.titleMedium),
        Text(' *', style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ]),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: items.entries
            .map((e) => FilterChip(
          label: Text(e.value),
          selected: s.species == e.key,
          onSelected: (val) => n.updateSpecies(e.key),
        ))
            .toList(),
      ),
      const SizedBox(height: 16),
    ]);
  }

  Widget _genderChips(BuildContext context, PetFormState s, PetFormNotifier n) {
    final items = {
      PetGender.male: 'Male',
      PetGender.female: 'Female',
      PetGender.unknown: 'Unknown',
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('Gender', style: Theme.of(context).textTheme.titleMedium),
        Text(' *', style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ]),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: items.entries
            .map((e) => ChoiceChip(
          label: Text(e.value),
          selected: s.gender == e.key,
          onSelected: (val) => n.updateGender(e.key),
        ))
            .toList(),
      ),
      const SizedBox(height: 16),
    ]);
  }
}
