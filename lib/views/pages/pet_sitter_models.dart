// Model for Species Pricing
class SpeciesPricing {
  final String species;
  final String icon;
  final double pricePerDay;

  SpeciesPricing({
    required this.species,
    required this.icon,
    required this.pricePerDay,
  });
}

// Model for Pet Sitter
class PetSitter {
  final String id;
  final String name;
  final String location;
  final String imageUrl;
  final double rating;
  final bool isAvailable;
  final String specialty;
  final List<SpeciesPricing> speciesPricing;

  PetSitter({
    required this.id,
    required this.name,
    required this.location,
    required this.imageUrl,
    required this.rating,
    required this.isAvailable,
    required this.specialty,
    required this.speciesPricing,
  });

  // Factory constructor to create PetSitter from Firestore documents
  factory PetSitter.fromFirestore({
    required String userId,
    required Map<String, dynamic> userData,
    required Map<String, dynamic> petSitterData,
  }) {
    // Get the price map and allowed species
    Map<String, dynamic> priceMap = petSitterData['price_of_pet_day'] ?? {};
    List<dynamic> allowedSpecies = petSitterData['allowed_species'] ?? [];

    // Create species pricing list
    List<SpeciesPricing> speciesPricing = [];
    for (String species in allowedSpecies) {
      double price = (priceMap[species] ?? 0).toDouble();
      String icon = _getSpeciesIcon(species);

      speciesPricing.add(SpeciesPricing(
        species: species,
        icon: icon,
        pricePerDay: price,
      ));
    }

    // Create specialty string from allowed species
    String specialty = allowedSpecies.isNotEmpty
        ? allowedSpecies.join(', ')
        : 'All Pets';

    return PetSitter(
      id: userId,
      name: userData['name'] ?? 'Unknown',
      location: petSitterData['district_of_residence'] ?? 'Unknown Location',
      imageUrl: userData['profile_photo'] ?? 'https://i.pravatar.cc/150?img=1',
      rating: (userData['rating'] ?? 4.5).toDouble(),
      isAvailable: petSitterData['availability'] ?? false,
      specialty: specialty,
      speciesPricing: speciesPricing,
    );
  }

  // Helper method to get icon for species
  static String _getSpeciesIcon(String species) {
    final iconMap = {
      'Dog': '🐕',
      'dog': '🐕',
      'Cat': '🐈',
      'cat': '🐈',
      'Bird': '🦜',
      'bird': '🦜',
      'Rabbit': '🐰',
      'rabbit': '🐰',
      'Hamster': '🐹',
      'hamster': '🐹',
      'Guinea Pig': '🐹',
      'guinea pig': '🐹',
      'Reptile': '🦎',
      'reptile': '🦎',
      'Small Dog': '🐕',
      'small dog': '🐕',
      'Large Dog': '🐕‍🦺',
      'large dog': '🐕‍🦺',
    };
    return iconMap[species] ?? '🐾';
  }
}