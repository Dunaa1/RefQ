class UserProfileModel {
  final String id;
  final String name;
  final String? photoUrl; // firebase storage string instead of url
  final bool isVolunteer;
  final bool isPetSitter;

  UserProfileModel({
    required this.id,
    required this.name,
    this.photoUrl,
    this.isVolunteer = false,
    this.isPetSitter = false,
  });

  factory UserProfileModel.fromMap(Map<String, dynamic> data, String id) {
    return UserProfileModel(
      id: id,
      name: data["name"] ?? "",
      photoUrl: data["profile_photo"], // firebase storage string
      isVolunteer: data["is_volunteer"] ?? false,
      isPetSitter: data["is_pet_sitter"] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "name": name,
      "profile_photo": photoUrl,
      "is_volunteer": isVolunteer,
      "is_pet_sitter": isPetSitter,
    };
  }

  UserProfileModel copyWith({
    String? name,
    String? photoUrl,
    bool? isVolunteer,
    bool? isPetSitter,
  }) {
    return UserProfileModel(
      id: id,
      name: name ?? this.name,
      photoUrl: photoUrl ?? this.photoUrl,
      isVolunteer: isVolunteer ?? this.isVolunteer,
      isPetSitter: isPetSitter ?? this.isPetSitter,
    );
  }
}