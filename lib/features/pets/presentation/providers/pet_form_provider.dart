import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../data/models/pet.dart';
import '../../data/repositories/pets_repository.dart';
import '../../domain/validators/pet_validators.dart';

final petsRepositoryProvider = Provider<PetsRepository>((ref) => PetsRepository());

final petFormProvider = StateNotifierProvider.autoDispose<PetFormNotifier, PetFormState>(
        (ref) => PetFormNotifier(ref.watch(petsRepositoryProvider)));

class PetFormState extends Equatable {
  final String name;
  final PetSpecies? species;
  final String breed;
  final PetGender? gender;
  final String age;
  final String medicalInfo;
  final String weight;
  final File? photo;
  final Map<String, String> errors;
  final bool isSaving;
  final bool isSuccess;
  final String? errorMessage;

  const PetFormState({
    this.name = '',
    this.species,
    this.breed = '',
    this.gender,
    this.age = '',
    this.medicalInfo = '',
    this.weight = '',
    this.photo,
    this.errors = const {},
    this.isSaving = false,
    this.isSuccess = false,
    this.errorMessage,
  });

  bool get isValid =>
      errors.isEmpty &&
          name.isNotEmpty &&
          species != null &&
          gender != null &&
          age.isNotEmpty &&
          weight.isNotEmpty;

  PetFormState copyWith({
    String? name,
    PetSpecies? species,
    String? breed,
    PetGender? gender,
    String? age,
    String? medicalInfo,
    String? weight,
    File? photo,
    bool clearPhoto = false,
    Map<String, String>? errors,
    bool? isSaving,
    bool? isSuccess,
    String? errorMessage,
  }) {
    return PetFormState(
      name: name ?? this.name,
      species: species ?? this.species,
      breed: breed ?? this.breed,
      gender: gender ?? this.gender,
      age: age ?? this.age,
      medicalInfo: medicalInfo ?? this.medicalInfo,
      weight: weight ?? this.weight,
      photo: clearPhoto ? null : (photo ?? this.photo),
      errors: errors ?? this.errors,
      isSaving: isSaving ?? this.isSaving,
      isSuccess: isSuccess ?? this.isSuccess,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props =>
      [name, species, breed, gender, age, medicalInfo, weight, photo, errors, isSaving, isSuccess, errorMessage];
}

class PetFormNotifier extends StateNotifier<PetFormState> {
  final PetsRepository _repo;
  PetFormNotifier(this._repo) : super(const PetFormState());

  void updateName(String v) {
    final e = PetValidators.validateName(v);
    final m = {...state.errors};
    e != null ? m['name'] = e : m.remove('name');
    state = state.copyWith(name: v, errors: m);
  }

  void updateSpecies(PetSpecies v) => state = state.copyWith(species: v);
  void updateBreed(String v) {
    final e = PetValidators.validateBreed(v);
    final m = {...state.errors};
    e != null ? m['breed'] = e : m.remove('breed');
    state = state.copyWith(breed: v, errors: m);
  }

  void updateGender(PetGender v) => state = state.copyWith(gender: v);

  void updateAge(String v) {
    final e = PetValidators.validateAge(v);
    final m = {...state.errors};
    e != null ? m['age'] = e : m.remove('age');
    state = state.copyWith(age: v, errors: m);
  }

  void updateMedicalInfo(String v) {
    final e = PetValidators.validateMedicalInfo(v);
    final m = {...state.errors};
    e != null ? m['medicalInfo'] = e : m.remove('medicalInfo');
    state = state.copyWith(medicalInfo: v, errors: m);
  }

  void updateWeight(String v) {
    final e = PetValidators.validateWeight(v);
    final m = {...state.errors};
    e != null ? m['weight'] = e : m.remove('weight');
    state = state.copyWith(weight: v, errors: m);
  }

  void updatePhoto(File? f) => state = state.copyWith(photo: f, clearPhoto: f == null);

  Future<String?> savePet() async {
    if (!state.isValid) return null;
    state = state.copyWith(isSaving: true, errorMessage: null);
    try {
      final pet = Pet(
        ownerUid: '',
        name: state.name,
        species: state.species!,
        breed: state.breed.isEmpty ? null : state.breed,
        gender: state.gender!,
        ageYears: double.parse(state.age),
        medicalInfo: state.medicalInfo.isEmpty ? null : state.medicalInfo,
        weightKg: double.parse(state.weight),
      );
      final id = await _repo.createPet(pet: pet, photo: state.photo);
      state = state.copyWith(isSaving: false, isSuccess: true);
      return id;
    } catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.toString());
      return null;
    }
  }
}