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
  PetSpecies? species;
  String breed = '';
  PetGender? gender;
  String age = '';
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
          age.trim().isNotEmpty &&
          weight.trim().isNotEmpty;

  void updateName(String v) {
    name = v;
    _setOrClear('name', PetValidators.validateName(v));
    notifyListeners();
  }

  void updateSpecies(PetSpecies v) {
    species = v;
    notifyListeners();
  }

  void updateBreed(String v) {
    breed = v;
    _setOrClear('breed', PetValidators.validateBreed(v));
    notifyListeners();
  }

  void updateGender(PetGender v) {
    gender = v;
    notifyListeners();
  }

  void updateAge(String v) {
    age = v;
    _setOrClear('age', PetValidators.validateAge(v));
    notifyListeners();
  }

  void updateMedicalInfo(String v) {
    medicalInfo = v;
    _setOrClear('medicalInfo', PetValidators.validateMedicalInfo(v));
    notifyListeners();
  }

  void updateWeight(String v) {
    weight = v;
    _setOrClear('weight', PetValidators.validateWeight(v));
    notifyListeners();
  }

  void updatePhoto(File? f) {
    photo = f;
    notifyListeners();
  }

  void reset() {
    name = '';
    species = null;
    breed = '';
    gender = null;
    age = '';
    medicalInfo = '';
    weight = '';
    photo = null;
    errors.clear();
    isSaving = false;
    notifyListeners();
  }

  Future<String?> save() async {
    // تأكد أن المستخدم مسجّل دخول
    if (FirebaseAuth.instance.currentUser == null) {
      errors['auth'] = 'Please login to save pet profile';
      notifyListeners();
      return null;
    }

    // تحقّق نهائي
    updateName(name);
    updateBreed(breed);
    updateAge(age);
    updateMedicalInfo(medicalInfo);
    updateWeight(weight);
    if (species == null) errors['species'] = 'Species is required';
    if (gender == null) errors['gender'] = 'Gender is required';
    notifyListeners();

    if (!isValid) return null;

    isSaving = true;
    notifyListeners();

    try {
      final pet = Pet(
        ownerUid: FirebaseAuth.instance.currentUser!.uid,
        name: name.trim(),
        species: species!,
        breed: breed.trim().isEmpty ? null : breed.trim(),
        gender: gender!,
        ageYears: double.parse(age.trim()),
        medicalInfo: medicalInfo.trim().isEmpty ? null : medicalInfo.trim(),
        weightKg: double.parse(weight.trim()),
      );

      final id = await repo.createPet(pet: pet, photo: photo);
      isSaving = false;
      notifyListeners();
      return id;
    } catch (e) {
      isSaving = false;
      errors['save'] = 'Failed to save pet: ${e.toString()}';
      notifyListeners();
      return null;
    }
  }

  void _setOrClear(String key, String? err) {
    if (err != null) {
      errors[key] = err;
    } else {
      errors.remove(key);
    }
  }
}
