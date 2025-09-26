import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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

    return Scaffold(
      appBar: AppBar(title: const Text('Create Pet')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Field(
                label: 'Pet Name *',
                error: c.errors['name'],
                child: TextFormField(
                  initialValue: c.name,
                  onChanged: c.updateName,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(hintText: 'e.g., Bella'),
                ),
              ),
              _SpeciesChips(
                value: c.species,
                onSelect: c.updateSpecies,
              ),
              _Field(
                label: 'Breed',
                error: c.errors['breed'],
                child: TextFormField(
                  initialValue: c.breed,
                  onChanged: c.updateBreed,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(hintText: 'optional'),
                ),
              ),
              _GenderChips(
                value: c.gender,
                onSelect: c.updateGender,
              ),
              _Field(
                label: 'Age (years) *',
                error: c.errors['age'],
                child: TextFormField(
                  initialValue: c.ageYears,
                  onChanged: c.updateAgeYears,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(hintText: 'e.g., 3.5'),
                ),
              ),
              _Field(
                label: 'Weight (kg) *',
                error: c.errors['weight'],
                child: TextFormField(
                  initialValue: c.weight,
                  onChanged: c.updateWeight,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(hintText: 'e.g., 4.2'),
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
                  decoration: const InputDecoration(
                    hintText: 'Vaccinations, allergies, medical conditions...',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              PhotoPickerWidget(
                photo: c.photo,
                onPhotoChanged: c.updatePhoto,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: (!c.isSaving && c.isValid) ? _save : null,
                  child: c.isSaving
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Text('Save'),
                ),
              ),
            ],
          ),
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
        Text(label, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        child,
        if (error != null) ...[
          const SizedBox(height: 6),
          Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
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
