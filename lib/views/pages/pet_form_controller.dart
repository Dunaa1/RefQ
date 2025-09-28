import 'package:flutter/foundation.dart';
import '../../features/pets/data/models/pet.dart';
import 'pets_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PetFormController extends ChangeNotifier {
  final PetsRepository repo;
  PetFormController(this.repo);

  String name = '';
  String? species;
  String breed = '';
  String? gender;
  String ageMonths = ''; // input as string
  String medicalInfo = '';
  String weight = ''; // input as string
  String? imageUrl;

  final Map<String, String> errors = {};
  bool isSaving = false;

  bool get isValid =>
      errors.isEmpty &&
          name.trim().isNotEmpty &&
          species != null &&
          gender != null &&
          ageMonths.trim().isNotEmpty &&
          double.tryParse(ageMonths.trim()) != null &&
          weight.trim().isNotEmpty &&
          double.tryParse(weight.trim()) != null;

  // ---------------- Updates ----------------
  void updateName(String v) {
    name = v;
    _set('name', v.trim().isEmpty ? 'Name is required' : null);
  }

  void updateSpecies(String v) {
    species = v;
    _set('species', (v.trim().isEmpty) ? 'Species is required' : null);
  }

  void updateBreed(String v) {
    breed = v;
    // optional, can add validation if needed
  }

  void updateGender(String v) {
    gender = v;
    _set('gender', (v.trim().isEmpty) ? 'Gender is required' : null);
  }

  void updateAgeMonths(String v) {
    ageMonths = v;
    final val = double.tryParse(v.trim());
    if (v.trim().isEmpty) {
      _set('age', 'Age is required');
    } else if (val == null || val < 0) {
      _set('age', 'Enter a valid number');
    } else {
      _set('age', null);
    }
  }

  void updateMedicalInfo(String v) {
    medicalInfo = v;
    // optional, can add validation if needed
  }

  void updateWeight(String v) {
    weight = v;
    final val = double.tryParse(v.trim());
    if (v.trim().isEmpty) {
      _set('weight', 'Weight is required');
    } else if (val == null || val <= 0) {
      _set('weight', 'Enter a valid weight');
    } else {
      _set('weight', null);
    }
  }

  void updateImageUrl(String? url) {
    imageUrl = url;
    notifyListeners();
  }

  // ---------------- Save ----------------
  Future<String?> save() async {
    if (FirebaseAuth.instance.currentUser == null) {
      errors['auth'] = 'Please login to save pet profile';
      notifyListeners();
      return null;
    }

    // re-validate
    updateName(name);
    updateBreed(breed);
    updateAgeMonths(ageMonths);
    updateMedicalInfo(medicalInfo);
    updateWeight(weight);
    if (species == null) errors['species'] = 'Species is required';
    if (gender == null) errors['gender'] = 'Gender is required';
    notifyListeners();
    if (!isValid) return null;

    isSaving = true;
    notifyListeners();

    try {
      final months = double.parse(ageMonths.trim());
      final petWeight = double.parse(weight.trim());

      final pet = Pet(
        id: '',
        ownerId: '',
        name: name.trim(),
        species: species!.trim(),
        breed: breed.trim(),
        gender: gender!.trim(),
        age: months, // double
        weight: petWeight, // double
        medicalInfo: medicalInfo.trim(),
        imageUrl: imageUrl ?? '',
        isForAdoption: false,
      );

      final id = await repo.createPet(draft: pet, photo: null);
      isSaving = false;
      notifyListeners();
      return id;
    } catch (e) {
      isSaving = false;
      errors['save'] = 'Failed to save pet';
      notifyListeners();
      return null;
    }
  }

  void _set(String key, String? err) {
    if (err != null) {
      errors[key] = err;
    } else {
      errors.remove(key);
    }
    notifyListeners();
  }
}
