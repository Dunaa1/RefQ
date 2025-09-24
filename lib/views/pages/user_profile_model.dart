class UserProfileModel {
  final String uid;
  final String name;
  final String phone;
  final String? photoUrl;

  UserProfileModel({
    required this.uid,
    required this.name,
    required this.phone,
    this.photoUrl,
  });

  factory UserProfileModel.fromFirestore(String uid, Map<String, dynamic> data) {
    return UserProfileModel(
      uid: uid,
      name: data['name'] ?? '',
      phone: data['phone'] ?? '',
      photoUrl: data['photoUrl'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'phone': phone,
      'photoUrl': photoUrl,
    };
  }

  UserProfileModel copyWith({
    String? name,
    String? phone,
    String? photoUrl,
  }) {
    return UserProfileModel(
      uid: uid,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
    );
  }
}
