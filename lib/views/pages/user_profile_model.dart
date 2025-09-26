class UserProfileModel {
  final String id;
  final String name;
  final String? profilePhotoBase64; // base64 string instead of url

  UserProfileModel({
    required this.id,
    required this.name,
    this.profilePhotoBase64,
  });

  factory UserProfileModel.fromMap(Map<String, dynamic> data, String id) {
    return UserProfileModel(
      id: id,
      name: data["name"] ?? "",
      profilePhotoBase64: data["profile_photo"], // base64 string
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "name": name,
      "profile_photo": profilePhotoBase64,
    };
  }

  UserProfileModel copyWith({
    String? name,
    String? profilePhotoBase64,
  }) {
    return UserProfileModel(
      id: id,
      name: name ?? this.name,
      profilePhotoBase64: profilePhotoBase64 ?? this.profilePhotoBase64,
    );
  }
}
