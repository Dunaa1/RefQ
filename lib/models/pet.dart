// lib/models/pet.dart
import 'package:flutter/foundation.dart';

/// موديل الحيوان (Pet)
/// الحقول المستخدمة في الشاشات:
/// - name, species, breed, gender, age (بالأشهر), medicalInfo, weight, isForAdoption, imageUrl
/// - id (معرّف الوثيقة في فايرستور)
@immutable
class Pet {
  final String id;
  final String name;
  final String species;
  final String breed;
  final String gender;
  /// العمر بالأشهر
  final int age;
  final String medicalInfo;
  final double weight;
  final bool isForAdoption;
  final String? imageUrl; // رابط الصورة (خارجي أو Storage)

  const Pet({
    required this.id,
    required this.name,
    required this.species,
    required this.breed,
    required this.gender,
    required this.age,
    required this.medicalInfo,
    required this.weight,
    required this.isForAdoption,
    this.imageUrl, // ← ليست مطلوبة
  });

  /// تحويل من خريطة (كما تأتي من فايرستور)
  /// يقبل مفاتيح بديلة:
  /// name/Name, medicalInfo/"medical information", weight/Weight, imageUrl/photoUrl/...
  factory Pet.fromMap(String id, Map<String, dynamic> data) {
    String _readString(List<String> keys, {String fallback = ''}) {
      for (final k in keys) {
        final v = data[k];
        if (v is String && v.trim().isNotEmpty) return v.trim();
        if (v != null) return v.toString().trim();
      }
      return fallback;
    }

    int _readInt(List<String> keys, {int fallback = 0}) {
      for (final k in keys) {
        final v = data[k];
        if (v is int) return v;
        if (v is double) return v.round();
        if (v is String) {
          final p = int.tryParse(v);
          if (p != null) return p;
          final pd = double.tryParse(v);
          if (pd != null) return pd.round();
        }
      }
      return fallback;
    }

    double _readDouble(List<String> keys, {double fallback = 0}) {
      for (final k in keys) {
        final v = data[k];
        if (v is double) return v;
        if (v is int) return v.toDouble();
        if (v is String) {
          final p = double.tryParse(v);
          if (p != null) return p;
        }
      }
      return fallback;
    }

    bool _readBool(List<String> keys, {bool fallback = false}) {
      for (final k in keys) {
        final v = data[k];
        if (v is bool) return v;
        if (v is String) {
          final s = v.toLowerCase().trim();
          if (s == 'true' || s == '1' || s == 'yes') return true;
          if (s == 'false' || s == '0' || s == 'no') return false;
        }
        if (v is num) return v != 0;
      }
      return fallback;
    }

    final name = _readString(['name', 'Name']);
    final species = _readString(['species', 'Species']);
    final breed = _readString(['breed', 'Breed']);
    final gender = _readString(['gender', 'Gender']);
    // العمر بالأشهر
    final age = _readInt(['age', 'Age', 'ageMonths', 'age_months'], fallback: 0);
    final medicalInfo =
        _readString(['medicalInfo', 'medical information', 'MedicalInfo', 'Medical information']);
    final weight = _readDouble(['weight', 'Weight'], fallback: 0);
    final isForAdoption =
        _readBool(['isForAdoption', 'forAdoption', 'IsForAdoption'], fallback: true);

    // مسميات بديلة للرابط
    final rawImage = _readString(['imageUrl', 'imageURL', 'photoUrl', 'photo', 'image'], fallback: '');
    final String? imageUrl = rawImage.isEmpty ? null : rawImage;

    return Pet(
      id: id,
      name: name,
      species: species,
      breed: breed,
      gender: gender,
      age: age,
      medicalInfo: medicalInfo,
      weight: weight,
      isForAdoption: isForAdoption,
      imageUrl: imageUrl,
    );
  }

  /// إلى خريطة (للحفظ في فايرستور)
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'species': species,
      'breed': breed,
      'gender': gender,
      'age': age, // أشهر
      'medicalInfo': medicalInfo,
      'weight': weight,
      'isForAdoption': isForAdoption,
      if (imageUrl != null && imageUrl!.isNotEmpty) 'imageUrl': imageUrl,
    };
  }

  Pet copyWith({
    String? id,
    String? name,
    String? species,
    String? breed,
    String? gender,
    int? age,
    String? medicalInfo,
    double? weight,
    bool? isForAdoption,
    String? imageUrl,
    bool clearImage = false,
  }) {
    return Pet(
      id: id ?? this.id,
      name: name ?? this.name,
      species: species ?? this.species,
      breed: breed ?? this.breed,
      gender: gender ?? this.gender,
      age: age ?? this.age,
      medicalInfo: medicalInfo ?? this.medicalInfo,
      weight: weight ?? this.weight,
      isForAdoption: isForAdoption ?? this.isForAdoption,
      imageUrl: clearImage ? null : (imageUrl ?? this.imageUrl),
    );
  }

  bool get hasImage => imageUrl?.isNotEmpty == true;

  @override
  String toString() {
    return 'Pet(id: $id, name: $name, species: $species, breed: $breed, '
        'gender: $gender, age(months): $age, weight: $weight, '
        'isForAdoption: $isForAdoption, imageUrl: $imageUrl)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Pet &&
        other.id == id &&
        other.name == name &&
        other.species == species &&
        other.breed == breed &&
        other.gender == gender &&
        other.age == age &&
        other.medicalInfo == medicalInfo &&
        other.weight == weight &&
        other.isForAdoption == isForAdoption &&
        other.imageUrl == imageUrl;
  }

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      species.hashCode ^
      breed.hashCode ^
      gender.hashCode ^
      age.hashCode ^
      medicalInfo.hashCode ^
      weight.hashCode ^
      isForAdoption.hashCode ^
      imageUrl.hashCode;
}
