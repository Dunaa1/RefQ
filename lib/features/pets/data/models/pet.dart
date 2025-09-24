import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum PetSpecies { cat, dog, other }
enum PetGender { male, female, unknown }

class Pet extends Equatable {
  final String? id;
  final String ownerUid;
  final String name;
  final PetSpecies species;
  final String? breed;
  final PetGender gender;
  final double ageYears;
  final String? medicalInfo;
  final double weightKg;
  final String? photoUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool offeredForAdoption;

  const Pet({
    this.id,
    required this.ownerUid,
    required this.name,
    required this.species,
    this.breed,
    required this.gender,
    required this.ageYears,
    this.medicalInfo,
    required this.weightKg,
    this.photoUrl,
    this.createdAt,
    this.updatedAt,
    this.offeredForAdoption = false,
  });

  factory Pet.fromJson(Map<String, dynamic> json) {
    return Pet(
      id: json['id'] as String?,
      ownerUid: json['ownerUid'] as String,
      name: (json['name'] as String).trim(),
      species: PetSpecies.values.firstWhere(
            (e) => e.name == json['species'],
        orElse: () => PetSpecies.other,
      ),
      breed: (json['breed'] as String?)?.trim(),
      gender: PetGender.values.firstWhere(
            (e) => e.name == json['gender'],
        orElse: () => PetGender.unknown,
      ),
      ageYears: (json['ageYears'] as num).toDouble(),
      medicalInfo: (json['medicalInfo'] as String?)?.trim(),
      weightKg: (json['weightKg'] as num).toDouble(),
      photoUrl: json['photoUrl'] as String?,
      createdAt: json['createdAt'] is Timestamp
          ? (json['createdAt'] as Timestamp).toDate()
          : null,
      updatedAt: json['updatedAt'] is Timestamp
          ? (json['updatedAt'] as Timestamp).toDate()
          : null,
      offeredForAdoption: json['offeredForAdoption'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'ownerUid': ownerUid,
      'name': name.trim(),
      'species': species.name,
      'gender': gender.name,
      'ageYears': ageYears,
      'weightKg': weightKg,
      'offeredForAdoption': offeredForAdoption,
    };
    if (breed != null && breed!.isNotEmpty) data['breed'] = breed!.trim();
    if (medicalInfo != null && medicalInfo!.isNotEmpty) {
      data['medicalInfo'] = medicalInfo!.trim();
    }
    if (photoUrl != null) data['photoUrl'] = photoUrl;
    return data;
  }

  Pet copyWith({
    String? id,
    String? ownerUid,
    String? name,
    PetSpecies? species,
    String? breed,
    PetGender? gender,
    double? ageYears,
    String? medicalInfo,
    double? weightKg,
    String? photoUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? offeredForAdoption,
  }) {
    return Pet(
      id: id ?? this.id,
      ownerUid: ownerUid ?? this.ownerUid,
      name: name ?? this.name,
      species: species ?? this.species,
      breed: breed ?? this.breed,
      gender: gender ?? this.gender,
      ageYears: ageYears ?? this.ageYears,
      medicalInfo: medicalInfo ?? this.medicalInfo,
      weightKg: weightKg ?? this.weightKg,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      offeredForAdoption: offeredForAdoption ?? this.offeredForAdoption,
    );
  }

  @override
  List<Object?> get props => [
    id,
    ownerUid,
    name,
    species,
    breed,
    gender,
    ageYears,
    medicalInfo,
    weightKg,
    photoUrl,
    createdAt,
    updatedAt,
    offeredForAdoption,
  ];
}
