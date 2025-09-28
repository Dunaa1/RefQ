import 'package:cloud_firestore/cloud_firestore.dart';

class Pet {
  final String id;
  final String ownerId;
  final String name;
  final String species;
  final String breed;
  final String gender;
  final double age;
  final double weight;
  final String medicalInfo;
  final String imageUrl;
  final bool isForAdoption;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Pet({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.species,
    required this.breed,
    required this.gender,
    required this.age,
    required this.weight,
    required this.medicalInfo,
    required this.imageUrl,
    required this.isForAdoption,
    this.createdAt,
    this.updatedAt,
  });

  factory Pet.fromMap(String id, Map<String, dynamic> json) {
    final created = json['createdAt'];
    final updated = json['updatedAt'];
    return Pet(
      id: id,
      ownerId: (json['ownerId'] ?? '') as String,
      name: (json['name'] ?? json['Name'] ?? '').toString(),
      species: (json['species'] ?? '').toString(),
      breed: (json['breed'] ?? '').toString(),
      gender: (json['gender'] ?? '').toString(),
      age: (json['age'] is num) ? (json['age'] as num).toDouble() : double.tryParse('${json['age'] ?? 0}') ?? 0,
      weight: (json['weight'] is num) ? (json['weight'] as num).toDouble() : double.tryParse('${json['weight'] ?? 0}') ?? 0,
      medicalInfo: (json['medicalInfo'] ?? '').toString(),
      imageUrl: (json['imageUrl'] ?? '').toString(),
      isForAdoption: (json['isForAdoption'] as bool?) ?? false,
      createdAt: created is Timestamp ? created.toDate() : null,
      updatedAt: updated is Timestamp ? updated.toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ownerId': ownerId,
      'name': name,
      'Name': name,
      'species': species,
      'breed': breed,
      'gender': gender,
      'age': age,
      'weight': weight,
      'medicalInfo': medicalInfo,
      'imageUrl': imageUrl,
      'isForAdoption': isForAdoption,
    };
  }

  Pet copyWith({
    String? id,
    String? ownerId,
    String? name,
    String? species,
    String? breed,
    String? gender,
    double? age,
    double? weight,
    String? medicalInfo,
    String? imageUrl,
    bool? isForAdoption,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Pet(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      species: species ?? this.species,
      breed: breed ?? this.breed,
      gender: gender ?? this.gender,
      age: age ?? this.age,
      weight: weight ?? this.weight,
      medicalInfo: medicalInfo ?? this.medicalInfo,
      imageUrl: imageUrl ?? this.imageUrl,
      isForAdoption: isForAdoption ?? this.isForAdoption,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}