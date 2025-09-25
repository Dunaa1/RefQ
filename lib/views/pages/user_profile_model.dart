class UserProfileModel {
  final String id;
  final String Name;
  final String? Profile_Photo;

  UserProfileModel({
    required this.id,
    required this.Name,
    this.Profile_Photo,
  });

  factory UserProfileModel.fromMap(Map<String, dynamic> data, String id) {
    return UserProfileModel(
      id: id,
      Name: data["Name"] ?? "",
      Profile_Photo: data["Profile_Photo"],
    );
  }

  UserProfileModel copyWith({
    String? name,
    String? photoUrl,
  }) {
    return UserProfileModel(
      id: id,
      Name: Name ?? this.Name,
      Profile_Photo: Profile_Photo ?? this.Profile_Photo,
    );
  }
}
