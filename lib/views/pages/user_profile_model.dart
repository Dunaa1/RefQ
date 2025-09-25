class UserProfileModel {
  final String id;
  final String name;
  final String? photoUrl;

  UserProfileModel({
    required this.id,
    required this.name,
    this.photoUrl,
  });

  factory UserProfileModel.fromMap(Map<String, dynamic> data, String id) {
    return UserProfileModel(
      id: id,
      name: data["name"] ?? "",
      photoUrl: data["photoUrl"],
    );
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
