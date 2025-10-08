import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:refq_app/views/pages/pet_sitter_models.dart';

import '../widgets/pet_sitter_card.dart';
import '../widgets/pet_sitter_details.dart';

class BoardingServicePage extends StatefulWidget {
  final String userId;

  const BoardingServicePage({super.key, required this.userId});

  @override
  State<BoardingServicePage> createState() => _BoardingServicePageState();
}

class _BoardingServicePageState extends State<BoardingServicePage> {
  List<PetSitter> petSitters = [];
  List<PetSitter> filteredPetSitters = [];
  bool isLoading = true;
  String? errorMessage;

  // Filter states
  String? selectedSpecies;
  String? districtSearchQuery;
  double? maxPrice;
  bool showAvailableOnly = false;

  // Available options
  List<String> availableSpecies = [];
  List<String> availableDistricts = [];

  @override
  void initState() {
    super.initState();
    _loadPetSitters();
  }

  // Load pet sitters data from Firestore
  Future<void> _loadPetSitters() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final FirebaseFirestore firestore = FirebaseFirestore.instance;

      // Get current logged-in user ID
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;

      // Get all pet sitters
      QuerySnapshot petSitterSnapshot = await firestore.collection('petSitter').get();

      List<PetSitter> loadedSitters = [];
      Set<String> speciesSet = {};
      Set<String> districtSet = {};

      // For each sitter, fetch corresponding user data
      for (var petSitterDoc in petSitterSnapshot.docs) {
        Map<String, dynamic> petSitterData =
        petSitterDoc.data() as Map<String, dynamic>;

        // Skip if user_id field is missing
        if (!petSitterData.containsKey('user_id')) continue;

        String userId = petSitterData['user_id'];

        // Skip if this is the current logged-in user
        if (userId == currentUserId) continue;

        // Get corresponding user document
        DocumentSnapshot userDoc =
        await firestore.collection('users').doc(userId).get();

        if (!userDoc.exists) continue;

        Map<String, dynamic> userData =
        userDoc.data() as Map<String, dynamic>;

        // Combine data into a PetSitter model
        PetSitter sitter = PetSitter.fromFirestore(
          userId: userId,
          userData: userData,
          petSitterData: petSitterData,
        );

        loadedSitters.add(sitter);

        // Collect unique species and districts
        for (var pricing in sitter.speciesPricing) {
          speciesSet.add(pricing.species);
        }
        if (sitter.location != 'Unknown Location') {
          districtSet.add(sitter.location);
        }
      }

      // Update state
      setState(() {
        petSitters = loadedSitters;
        filteredPetSitters = loadedSitters;
        availableSpecies = speciesSet.toList()..sort();
        availableDistricts = districtSet.toList()..sort();
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = 'Error loading pet sitters: $e';
        isLoading = false;
      });
      print('Error loading pet sitters: $e');
    }
  }

  void _applyFilters() {
    setState(() {
      filteredPetSitters = petSitters.where((sitter) {
        // Filter by availability
        if (showAvailableOnly && !sitter.isAvailable) {
          return false;
        }

        // Filter by species
        if (selectedSpecies != null) {
          bool hasSpecies = sitter.speciesPricing.any(
                (pricing) => pricing.species == selectedSpecies,
          );
          if (!hasSpecies) {
            return false;
          }
        }

        // Filter by district search
        if (districtSearchQuery != null && districtSearchQuery!.isNotEmpty) {
          if (!sitter.location.toLowerCase().contains(districtSearchQuery!.toLowerCase())) {
            return false;
          }
        }

        // Filter by price
        if (maxPrice != null && selectedSpecies != null) {
          var speciesPricing = sitter.speciesPricing.firstWhere(
                (pricing) => pricing.species == selectedSpecies,
            orElse: () => SpeciesPricing(
              species: '',
              icon: '',
              pricePerDay: double.infinity,
            ),
          );

          if (speciesPricing.pricePerDay > maxPrice!) {
            return false;
          }
        }

        return true;
      }).toList();
    });
  }

  // Clear all filters
  void _clearFilters() {
    setState(() {
      selectedSpecies = null;
      districtSearchQuery = null;
      maxPrice = null;
      showAvailableOnly = false;
      filteredPetSitters = petSitters;
    });
  }

  // Show district selection sheet
  void _showDistrictSheet() {
    String searchQuery = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return DraggableScrollableSheet(
            initialChildSize: 0.7,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            expand: false,
            builder: (context, scrollController) {
              return Column(
                children: [
                  Container(
                    color: const Color(0xFFB3D9F2),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        // Header with close button
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.close, size: 28),
                              onPressed: () => Navigator.pop(context),
                            ),
                            const Text(
                              'Select Neighborhood',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 48),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // Search field
                        TextField(
                          decoration: InputDecoration(
                            hintText: 'Search neighborhood',
                            prefixIcon: const Icon(Icons.search),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                          onChanged: (value) {
                            setModalState(() {
                              searchQuery = value;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  // District list
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      children: availableDistricts
                          .where((district) {
                        if (searchQuery.isEmpty) {
                          return true;
                        }
                        return district.toLowerCase().contains(searchQuery.toLowerCase());
                      }).map((district) {
                        final isSelected = districtSearchQuery == district;
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
                          title: Text(
                            district,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected ? const Color(0xFF0C1B4D) : Colors.black,
                            ),
                          ),
                          trailing: isSelected
                              ? const Icon(
                            Icons.check,
                            color: Color(0xFF0C1B4D),
                            size: 24,
                          )
                              : const Icon(Icons.chevron_right, color: Colors.grey),
                          onTap: () {
                            setState(() {
                              districtSearchQuery = district;
                            });
                            _applyFilters();
                            Navigator.pop(context);
                          },
                        );
                      }).toList(),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  // Show filter bottom sheet
  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return DraggableScrollableSheet(
            initialChildSize: 0.7,
            minChildSize: 0.5,
            maxChildSize: 0.9,
            expand: false,
            builder: (context, scrollController) {
              return Container(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Filter Pet Sitters',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setModalState(() {
                              selectedSpecies = null;
                              districtSearchQuery = null;
                              maxPrice = null;
                              showAvailableOnly = false;
                            });
                          },
                          child: const Text('Clear All'),
                        ),
                      ],
                    ),
                    const Divider(),

                    Expanded(
                      child: ListView(
                        controller: scrollController,
                        children: [
                          // Availability filter
                          SwitchListTile(
                            title: const Text('Show Available Only'),
                            value: showAvailableOnly,
                            onChanged: (value) {
                              setModalState(() {
                                showAvailableOnly = value;
                              });
                            },
                            activeColor: const Color(0xFF429FF2),
                          ),

                          const SizedBox(height: 16),

                          // Species filter
                          const Text(
                            'Species',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            value: selectedSpecies,
                            decoration: InputDecoration(
                              hintText: 'Select species',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                            items: [
                              const DropdownMenuItem(
                                value: null,
                                child: Text('All Species'),
                              ),
                              ...availableSpecies.map((species) {
                                return DropdownMenuItem(
                                  value: species,
                                  child: Text(species),
                                );
                              }),
                            ],
                            onChanged: (value) {
                              setModalState(() {
                                selectedSpecies = value;
                                if (value == null) {
                                  maxPrice = null;
                                }
                              });
                            },
                          ),

                          const SizedBox(height: 16),

                          // District filter
                          const Text(
                            'Neighborhood',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          InkWell(
                            onTap: _showDistrictSheet,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey[400]!),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    districtSearchQuery ?? 'All Neighborhoods',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: Colors.black,
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right,
                                    color: Colors.grey[600],
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Price filter (only if species is selected)
                          if (selectedSpecies != null) ...[
                            const Text(
                              'Maximum Price per Day',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              initialValue: maxPrice?.toString() ?? '',
                              decoration: InputDecoration(
                                hintText: 'Enter max price',
                                prefixText: 'SAR ',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                              ),
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              onChanged: (value) {
                                setModalState(() {
                                  maxPrice = double.tryParse(value);
                                });
                              },
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Apply button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () {
                          _applyFilters();
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0C1B4D),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Apply Filters',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasActiveFilters = selectedSpecies != null ||
        districtSearchQuery != null ||
        maxPrice != null ||
        showAvailableOnly;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(MediaQuery.of(context).padding.top + 80),
        child: Container(
          height: MediaQuery.of(context).padding.top + 80,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF64ADEF),
                Color(0xFFC2EBFF),
                Color(0xFF64ADEF),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(25),
              bottomRight: Radius.circular(25),
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Left side - Back arrow
                  IconButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Color(0xFF0C1B4D),
                      size: 28,
                    ),
                  ),
                  // Center - Title
                  Expanded(
                    child: Text(
                      'Pet Boarding Service',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0C1B4D),
                      ),
                    ),
                  ),
                  // Right side - Filter icon with badge
                  Stack(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.filter_list),
                        color: const Color(0xFF0C1B4D),
                        iconSize: 28,
                        onPressed: _showFilterSheet,
                      ),
                      if (hasActiveFilters)
                        Positioned(
                          right: 8,
                          top: 8,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFF429FF2),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Active filters chips
          if (hasActiveFilters)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.white,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (showAvailableOnly)
                    Chip(
                      label: const Text('Available Only'),
                      backgroundColor: const Color(0xFF429FF2).withOpacity(0.1),
                      deleteIcon: const Icon(Icons.close, size: 18),
                      onDeleted: () {
                        setState(() {
                          showAvailableOnly = false;
                        });
                        _applyFilters();
                      },
                    ),
                  if (selectedSpecies != null)
                    Chip(
                      label: Text(selectedSpecies!),
                      backgroundColor: const Color(0xFF429FF2).withOpacity(0.1),
                      deleteIcon: const Icon(Icons.close, size: 18),
                      onDeleted: () {
                        setState(() {
                          selectedSpecies = null;
                          maxPrice = null;
                        });
                        _applyFilters();
                      },
                    ),
                  if (districtSearchQuery != null && districtSearchQuery!.isNotEmpty)
                    Chip(
                      label: Text(districtSearchQuery!),
                      backgroundColor: const Color(0xFF429FF2).withOpacity(0.1),
                      deleteIcon: const Icon(Icons.close, size: 18),
                      onDeleted: () {
                        setState(() {
                          districtSearchQuery = null;
                        });
                        _applyFilters();
                      },
                    ),
                  if (maxPrice != null)
                    Chip(
                      label: Text('Max: SAR ${maxPrice!.toStringAsFixed(0)}'),
                      backgroundColor: const Color(0xFF429FF2).withOpacity(0.1),
                      deleteIcon: const Icon(Icons.close, size: 18),
                      onDeleted: () {
                        setState(() {
                          maxPrice = null;
                        });
                        _applyFilters();
                      },
                    ),
                  TextButton.icon(
                    onPressed: _clearFilters,
                    icon: const Icon(Icons.clear_all, size: 16),
                    label: const Text('Clear All'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                  ),
                ],
              ),
            ),

          // Main content
          Expanded(
            child: isLoading
                ? const Center(
              child: CircularProgressIndicator(),
            )
                : errorMessage != null
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Colors.red[400],
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      errorMessage!,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _loadPetSitters,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
                : filteredPetSitters.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.pets,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    hasActiveFilters
                        ? 'No pet sitters match your filters'
                        : 'No pet sitters available',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                    ),
                  ),
                  if (hasActiveFilters) ...[
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: _clearFilters,
                      child: const Text('Clear Filters'),
                    ),
                  ],
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadPetSitters,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filteredPetSitters.length,
                itemBuilder: (context, index) {
                  return PetSitterCard(
                    sitter: filteredPetSitters[index],
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PetSitterDetailPage(
                            sitter: filteredPetSitters[index],
                            userId: widget.userId,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}