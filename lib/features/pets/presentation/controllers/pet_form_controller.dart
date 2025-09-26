import 'dart:io';
import 'package:flutter/foundation.dart';
import '../../data/models/pet.dart';
import '../../data/repositories/pets_repository.dart';
import '../../domain/validators/pet_validators.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PetFormController extends ChangeNotifier {
  final PetsRepository repo;
  PetFormController(this.repo);

  String name = '';
  String? species;
  String breed = '';
  String? gender;
  String ageYears = '';
  String medicalInfo = '';
  String weight = '';
  File? photo;

  final Map<String, String> errors = {};
  bool isSaving = false;

  bool get isValid =>
      errors.isEmpty &&
          name.trim().isNotEmpty &&
          species != null &&
          gender != null &&
          ageYears.trim().isNotEmpty &&
          weight.trim().isNotEmpty;

  void updateName(String v) {
    name = v;
    _set('name', PetValidators.validateName(v));
  }

  void updateSpecies(String v) {
    species = v;
    notifyListeners();
  }

  void updateBreed(String v) {
    breed = v;
    _set('breed', PetValidators.validateBreed(v));
  }

  void updateGender(String v) {
    gender = v;
    notifyListeners();
  }

  void updateAgeYears(String v) {
    ageYears = v;
    _set('age', PetValidators.validateAgeYears(v));
  }

  void updateMedicalInfo(String v) {
    medicalInfo = v;
    _set('medicalInfo', PetValidators.validateMedicalInfo(v));
  }

  void updateWeight(String v) {
    weight = v;
    _set('weight', PetValidators.validateWeight(v));
  }

  void updatePhoto(File? f) {
    photo = f;
    notifyListeners();
  }

  Future<String?> save() async {
    if (FirebaseAuth.instance.currentUser == null) {
      errors['auth'] = 'Please login to save pet profile';
      notifyListeners();
      return null;
    }

    updateName(name);
    updateBreed(breed);
    updateAgeYears(ageYears);
    updateMedicalInfo(medicalInfo);
    updateWeight(weight);
    if (species == null) errors['species'] = 'Species is required';
    if (gender == null) errors['gender'] = 'Gender is required';
    notifyListeners();
    if (!isValid) return null;

    isSaving = true;
    notifyListeners();

    try {
      final months = (double.parse(ageYears.trim()) * 12).round();
      final pet = Pet(
        id: '',
        ownerId: '',
        name: name.trim(),
        species: species!.trim(),
        breed: breed.trim(),
        gender: gender!.trim(),
        age: months,
        weight: double.parse(weight.trim()),
        medicalInfo: medicalInfo.trim(),
        imageUrl: '',
        isForAdoption: false,
      );
      final id = await repo.createPet(draft: pet, photo: photo);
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
