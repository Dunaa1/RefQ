class UserProfileModel {
  final String id;
  final String name;
  final String? photoUrl; // firebase storage string instead of url

  UserProfileModel({
    required this.id,
    required this.name,
    this.photoUrl,
  });

  factory UserProfileModel.fromMap(Map<String, dynamic> data, String id) {
    return UserProfileModel(
      id: id,
      name: data["name"] ?? "",
      photoUrl: data["profile_photo"], // firebase storage string
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "name": name,
      "profile_photo": photoUrl,
    };
  }

  UserProfileModel copyWith({
    String? name,
    String? photoUrl,
  }) {
    return UserProfileModel(
      id: id,
      name: name ?? this.name,
      photoUrl: photoUrl ?? this.photoUrl,
    );
  }
}