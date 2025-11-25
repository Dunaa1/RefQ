class UserProfileModel {
  final String id;
  final String name;
  final String? photoUrl; // firebase storage string instead of url
  final bool isVolunteer;
  final bool isPetSitter;
  final double? latitude;
  final double? longitude;



  UserProfileModel({
    required this.id,
    required this.name,
    this.photoUrl,
    this.isVolunteer = false,
    this.isPetSitter = false,
    this.latitude,
    this.longitude,
  });

  factory UserProfileModel.fromMap(Map<String, dynamic> data, String id) {
    return UserProfileModel(
      id: id,
      name: data["name"] ?? "",
      photoUrl: data["profile_photo"], // firebase storage string
      isVolunteer: data["is_volunteer"] ?? false,
      isPetSitter: data["is_pet_sitter"] ?? false,
      latitude: data['latitude'],
      longitude: data['longitude'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "name": name,
      "profile_photo": photoUrl,
      "is_volunteer": isVolunteer,
      "is_pet_sitter": isPetSitter,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  UserProfileModel copyWith({
    String? name,
    String? photoUrl,
    bool? isVolunteer,
    bool? isPetSitter,
    double? latitude,
    double? longitude,
  }) {
    return UserProfileModel(
      id: id,
      name: name ?? this.name,
      photoUrl: photoUrl ?? this.photoUrl,
      isVolunteer: isVolunteer ?? this.isVolunteer,
      isPetSitter: isPetSitter ?? this.isPetSitter,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }
}