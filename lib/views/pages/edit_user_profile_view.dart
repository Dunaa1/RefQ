// Add imports if not present
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:refq_app/views/pages/user_profile_controller.dart';
import 'package:refq_app/views/pages/custom_top_bar.dart';
import 'package:refq_app/views/pages/user_profile_model.dart';
import 'package:refq_app/views/pages/stripe_connect_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:refq_app/views/pages/stripe_webview_page.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late TextEditingController _nameController;
  final TextEditingController _districtController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _otherSpeciesController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  File? _pickedImageFile;
  bool _removeProfileImage = false;
  bool _isSaving = false;
  bool _isVolunteer = false;
  bool _isPetSitter = false;
  bool _isAvailable = false;
  bool _isStripeConnected = false;
  bool _showOtherSpeciesField = false;
  String _otherSpeciesError = '';
  String _otherSpeciesSuccess = '';
  String _validatedOtherSpecies = '';

  final ImagePicker _picker = ImagePicker();

  // Pet Sitter specific fields
  List<String> speciesList = [];
  List<String> selectedSpeciesNames = [];
  Map<String, TextEditingController> speciesPriceControllers = {};
  Map<String, String> priceErrors = {};
  Map<String, String> fieldErrors = {};
  bool isLoadingSpecies = false;
  String? petSitterDocId;

  List<String> neighborhoods = [];
  List<String> filteredNeighborhoods = [];
  bool isLoadingNeighborhoods = false;

  // Validation lists
  final List<String> notAnimals = [
    'table', 'chair', 'car', 'house', 'book', 'phone', 'computer',
    'pen', 'paper', 'door', 'window', 'wall', 'floor', 'ceiling'
  ];

  @override
  void initState() {
    super.initState();
    filteredNeighborhoods = neighborhoods;
    final user = context.read<UserProfileController>().currentUser;
    _nameController = TextEditingController(text: user?.name ?? "");
    _pickedImageFile = null;
    _isVolunteer = user?.isVolunteer ?? false;
    _isPetSitter = user?.isPetSitter ?? false;
    _fetchSpeciesData();
    _fetchNeighborhoods();
    if (_isPetSitter) {
      _loadPetSitterData();
    }
    _checkStripeStatus();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _districtController.dispose();
    _searchController.dispose();
    _otherSpeciesController.dispose();
    for (var controller in speciesPriceControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _fetchNeighborhoods() async {
    setState(() {
      isLoadingNeighborhoods = true;
    });

    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('neighborhoods')
          .get();

      List<String> fetchedNeighborhoods = [];
      for (var document in snapshot.docs) {
        var data = document.data() as Map<String, dynamic>?;
        if (data != null && data['name'] != null) {
          String name = data['name'].toString();
          if (name.isNotEmpty && !fetchedNeighborhoods.contains(name)) {
            fetchedNeighborhoods.add(name);
          }
        }
      }

      fetchedNeighborhoods.sort((a, b) {
        String aChar = a.length >= 3 ? a[2].toLowerCase() : a.toLowerCase();
        String bChar = b.length >= 3 ? b[2].toLowerCase() : b.toLowerCase();
        return aChar.compareTo(bChar);
      });

      setState(() {
        neighborhoods = fetchedNeighborhoods;
        filteredNeighborhoods = fetchedNeighborhoods;
      });
    } catch (e) {
      print('Error fetching neighborhoods: $e');
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading neighborhoods: $e'))
      );
    } finally {
      setState(() {
        isLoadingNeighborhoods = false;
      });
    }
  }

  Future<void> _fetchSpeciesData() async {
    setState(() {
      isLoadingSpecies = true;
    });

    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance.collection('type').get();
      List<String> fetchedSpecies = [];
      for (var document in snapshot.docs) {
        var data = document.data() as Map<String, dynamic>?;
        if (data != null && data['species'] != null) {
          String species = data['species'].toString();
          if (species.isNotEmpty && !fetchedSpecies.contains(species)) {
            fetchedSpecies.add(species);
          }
        }
      }

      setState(() {
        speciesList = fetchedSpecies;
      });
    } catch (e) {
      print('Error fetching species data: $e');
    } finally {
      setState(() {
        isLoadingSpecies = false;
      });
    }
  }

  Future<void> _loadPetSitterData() async {
    final controller = context.read<UserProfileController>();
    final userId = controller.currentUser?.id;
    if (userId == null) return;

    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('petSitter')
          .where('user_id', isEqualTo: userId)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        var doc = snapshot.docs.first;
        petSitterDocId = doc.id;
        var data = doc.data() as Map<String, dynamic>;

        setState(() {
          _districtController.text = data['district_of_residence'] ?? '';
          _isAvailable = data['availability'] ?? false;

          if (data['allowed_species'] != null) {
            selectedSpeciesNames = List<String>.from(data['allowed_species']);
          }

          if (data['price_of_pet_day'] != null) {
            Map<String, dynamic> prices = Map<String, dynamic>.from(data['price_of_pet_day']);
            prices.forEach((species, price) {
              speciesPriceControllers[species] = TextEditingController(text: price.toString());
            });
          }
          _isStripeConnected = data['stripeAccountId'] != null && data['stripeAccountId'].toString().isNotEmpty;
        });
      }
    } catch (e) {
      print('Error loading pet sitter data: $e');
    }
  }

  void _validateOtherSpeciesRealtime(String value) {
    value = value.trim();

    if (value.isEmpty) {
      setState(() {
        _otherSpeciesError = '';
        _otherSpeciesSuccess = '';
        _validatedOtherSpecies = '';
        if (speciesPriceControllers.containsKey('__temp_other__')) {
          speciesPriceControllers['__temp_other__']?.dispose();
          speciesPriceControllers.remove('__temp_other__');
        }
      });
      return;
    }

    String lowerValue = value.toLowerCase();
    String capitalizedValue = value[0].toUpperCase() + value.substring(1).toLowerCase();

    // Check if it's already in the main species list
    if (speciesList.any((s) => s.toLowerCase() == lowerValue)) {
      setState(() {
        _otherSpeciesError = 'This species is already in the list. Please select it from above.';
        _otherSpeciesSuccess = '';
        _validatedOtherSpecies = '';
      });
      return;
    }

    // Check if it's already selected
    if (selectedSpeciesNames.any((s) => s.toLowerCase() == lowerValue)) {
      setState(() {
        _otherSpeciesError = 'This species has already been added.';
        _otherSpeciesSuccess = '';
        _validatedOtherSpecies = '';
      });
      return;
    }

    // Check if it's clearly not an animal
    if (notAnimals.contains(lowerValue)) {
      setState(() {
        _otherSpeciesError = 'Please enter a valid animal type, not an object.';
        _otherSpeciesSuccess = '';
        _validatedOtherSpecies = '';
      });
      return;
    }

    // Basic validation: should contain only letters and spaces
    if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(value)) {
      setState(() {
        _otherSpeciesError = 'Please use only letters for the animal name.';
        _otherSpeciesSuccess = '';
        _validatedOtherSpecies = '';
      });
      return;
    }

    // Minimum length check
    if (value.length < 2) {
      setState(() {
        _otherSpeciesError = 'Animal name must be at least 2 characters long.';
        _otherSpeciesSuccess = '';
        _validatedOtherSpecies = '';
      });
      return;
    }

    // Valid animal name
    setState(() {
      _otherSpeciesError = '';
      _otherSpeciesSuccess = '✓ "$capitalizedValue" looks valid! Add a price below.';
      _validatedOtherSpecies = capitalizedValue;

      if (!speciesPriceControllers.containsKey('__temp_other__')) {
        speciesPriceControllers['__temp_other__'] = TextEditingController();
      }
    });
  }

  void _handleOtherSpeciesCheckbox(bool? value) {
    setState(() {
      if (value == true) {
        _showOtherSpeciesField = true;
        fieldErrors['Species'] = '';
      } else {
        _showOtherSpeciesField = false;
        _otherSpeciesController.clear();
        _otherSpeciesError = '';
        _otherSpeciesSuccess = '';
        _validatedOtherSpecies = '';

        if (speciesPriceControllers.containsKey('__temp_other__')) {
          speciesPriceControllers['__temp_other__']?.dispose();
          speciesPriceControllers.remove('__temp_other__');
        }

        selectedSpeciesNames.removeWhere((species) =>
        !speciesList.contains(species) && species != 'Other'
        );
      }
    });
  }

  void _showNeighborhoodSelector(BuildContext context) {
    TextEditingController localSearchController = TextEditingController();
    List<String> localFilteredNeighborhoods = List.from(neighborhoods);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.9,
              minChildSize: 0.5,
              maxChildSize: 0.9,
              expand: false,
              builder: (context, scrollController) {
                return Column(
                  children: [
                    Container(
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Color(0xFFC2EBFF),
                        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              IconButton(
                                icon: Icon(Icons.close),
                                onPressed: () => Navigator.pop(context),
                              ),
                              Expanded(
                                child: Text(
                                  'Select Neighborhood',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              SizedBox(width: 48),
                            ],
                          ),
                          SizedBox(height: 10),
                          TextField(
                            controller: localSearchController,
                            decoration: InputDecoration(
                              hintText: 'Search neighborhood',
                              prefixIcon: Icon(Icons.search),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            onChanged: (value) {
                              setModalState(() {
                                String query = value.toLowerCase().replaceAll(' ', '');
                                if (query.isEmpty) {
                                  localFilteredNeighborhoods = neighborhoods;
                                } else {
                                  localFilteredNeighborhoods = neighborhoods
                                      .where((neighborhood) =>
                                      neighborhood.toLowerCase().replaceAll(' ', '').contains(query))
                                      .toList();
                                }
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: isLoadingNeighborhoods
                          ? Center(child: CircularProgressIndicator())
                          : localFilteredNeighborhoods.isEmpty
                          ? Center(
                        child: Text(
                          'No neighborhoods found',
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                          : ListView.builder(
                        controller: scrollController,
                        itemCount: localFilteredNeighborhoods.length,
                        itemBuilder: (context, index) {
                          final neighborhood = localFilteredNeighborhoods[index];
                          final isSelected = _districtController.text == neighborhood;
                          return Container(
                            color: Colors.white,
                            child: ListTile(
                              title: Text(
                                neighborhood,
                                style: TextStyle(
                                  color: isSelected ? Color(0xFF000080) : Colors.black,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                              trailing: isSelected
                                  ? Icon(Icons.check, color: Color(0xFF000080))
                                  : Icon(Icons.chevron_right, color: Colors.grey),
                              onTap: () {
                                setState(() {
                                  _districtController.text = neighborhood;
                                  fieldErrors['Neighborhood'] = '';
                                });
                                Navigator.pop(context);
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _pickImage() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Color(0xFF0C1B4D)),
                title: const Text('Take Photo'),
                onTap: () async {
                  Navigator.pop(context);
                  final picked = await _picker.pickImage(
                    source: ImageSource.camera,
                    imageQuality: 75,
                  );
                  if (picked != null) {
                    setState(() {
                      _pickedImageFile = File(picked.path);
                      _removeProfileImage = false;
                    });
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Color(0xFF0C1B4D)),
                title: const Text('Choose from Gallery'),
                onTap: () async {
                  Navigator.pop(context);
                  final picked = await _picker.pickImage(
                    source: ImageSource.gallery,
                    imageQuality: 75,
                  );
                  if (picked != null) {
                    setState(() {
                      _pickedImageFile = File(picked.path);
                      _removeProfileImage = false;
                    });
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('Remove Current Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _removeImage();
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.close, color: Colors.grey),
                title: const Text('Cancel'),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        );
      },
    );
  }

  void _removeImage() {
    setState(() {
      _pickedImageFile = null;
      _removeProfileImage = true;
    });
  }

  void _showDisablePetSitterDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: Colors.white,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Color(0xFF429FF2).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    color: Color(0xFF429FF2),
                    size: 48,
                  ),
                ),

                const SizedBox(height: 20),

                const Text(
                  'Important Notice',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0C1B4D),
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 16),

                const Text(
                  'If you choose to disable or turn off your PetSitter status, please be aware that your information will be permanently deleted.\n\nHowever, you have another option: instead of disabling your status, you can simply switch to "unavailable."',
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.black87,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 24),

                Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(context);
                          setState(() {
                            _isPetSitter = false;
                          });

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Pet Sitter information will be deleted when you save changes'),
                              backgroundColor: Colors.red.shade700,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red.shade600,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 2,
                        ),
                        child: const Text(
                          'Delete Your Information',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          setState(() {
                            _isAvailable = false;
                          });

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Your status has been set to unavailable'),
                              backgroundColor: Colors.green.shade700,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0C1B4D),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 2,
                        ),
                        child: const Text(
                          'Switch to Unavailable Status',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.grey.shade700,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  bool _validatePrice(String price) {
    final regex = RegExp(r'^\d+(\.\d+)?$');
    return regex.hasMatch(price) && price.isNotEmpty;
  }

  bool _validatePetSitterFields() {
    if (!_isPetSitter) return true;

    bool valid = true;

    // Handle "Other" species if valid
    if (_showOtherSpeciesField && _validatedOtherSpecies.isNotEmpty) {
      if (!selectedSpeciesNames.contains(_validatedOtherSpecies)) {
        selectedSpeciesNames.add(_validatedOtherSpecies);

        if (speciesPriceControllers.containsKey('__temp_other__')) {
          speciesPriceControllers[_validatedOtherSpecies] = speciesPriceControllers['__temp_other__']!;
          speciesPriceControllers.remove('__temp_other__');
        } else {
          speciesPriceControllers[_validatedOtherSpecies] = TextEditingController();
        }
      }
    } else if (_showOtherSpeciesField && _otherSpeciesController.text.trim().isNotEmpty) {
      valid = false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_otherSpeciesError.isNotEmpty ? _otherSpeciesError : 'Please enter a valid animal name.'),
          backgroundColor: Colors.red,
        ),
      );
    }

    // Validate that at least one species is selected
    if (selectedSpeciesNames.isEmpty) {
      setState(() {
        fieldErrors['Species'] = 'Please select at least one pet species.';
      });
      valid = false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please select at least one pet species.'),
          backgroundColor: Colors.red,
        ),
      );
    } else {
      setState(() {
        fieldErrors['Species'] = '';
      });
    }

    // Validate neighborhood
    if (_districtController.text.trim().isEmpty) {
      setState(() {
        fieldErrors['Neighborhood'] = 'Neighborhood is required.';
      });
      valid = false;
    } else {
      setState(() {
        fieldErrors['Neighborhood'] = '';
      });
    }

    // Validate prices for all selected species
    for (var species in selectedSpeciesNames) {
      String priceText = speciesPriceControllers[species]?.text.trim() ?? '';

      if (priceText.isEmpty) {
        setState(() {
          priceErrors[species] = 'Price is required for $species.';
        });
        valid = false;
      } else if (!_validatePrice(priceText)) {
        setState(() {
          priceErrors[species] = 'Please enter a valid price (numbers only).';
        });
        valid = false;
      } else {
        double price = double.tryParse(priceText) ?? 0;
        if (price <= 0) {
          setState(() {
            priceErrors[species] = 'Price must be greater than 0.';
          });
          valid = false;
        } else {
          setState(() {
            priceErrors[species] = '';
          });
        }
      }
    }

    if (!valid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please fix all errors before saving.'),
          backgroundColor: Colors.red,
        ),
      );
    }

    return valid;
  }

  Map<String, dynamic> _getSpeciesPrices() {
    Map<String, dynamic> prices = {};
    for (var species in selectedSpeciesNames) {
      String priceText = speciesPriceControllers[species]?.text ?? '0';
      priceText = priceText.replaceAll(RegExp(r'[^0-9.]'), '');
      double priceValue = double.tryParse(priceText) ?? 0.0;
      prices[species] = priceValue;
    }
    return prices;
  }

  Future<void> _saveChanges() async {
    if (_isPetSitter && !_isStripeConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ You must connect your Stripe account before saving.'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    if (!_validatePetSitterFields()) return;

    final controller = context.read<UserProfileController>();
    final userId = controller.currentUser?.id;
    if (userId == null) return;

    setState(() => _isSaving = true);

    try {
      String? photoUrl = controller.currentUser?.photoUrl;

      if (_pickedImageFile != null) {
        photoUrl = await controller.uploadProfilePicture(userId, _pickedImageFile!);
      }

      if (_removeProfileImage) {
        photoUrl = "";
      }

      await controller.updateUser(userId, {
        "name": _nameController.text.trim(),
        "profile_photo": photoUrl ?? "",
        "is_volunteer": _isVolunteer,
        "is_pet_sitter": _isPetSitter,
      });

      // Save or update pet sitter info
      if (_isPetSitter) {
        // Add new species to type collection if it's from "Other"
        if (_validatedOtherSpecies.isNotEmpty && !speciesList.contains(_validatedOtherSpecies)) {
          try {
            await FirebaseFirestore.instance.collection('type').add({
              'species': _validatedOtherSpecies,
            });
            print('New species added to type collection: $_validatedOtherSpecies');
          } catch (e) {
            print('Error adding species to type collection: $e');
          }
        }

        Map<String, dynamic> petSitterData = {
          'allowed_species': selectedSpeciesNames,
          'availability': _isAvailable,
          'district_of_residence': _districtController.text.trim(),
          'price_of_pet_day': _getSpeciesPrices(),
          'user_id': userId,
        };

        if (petSitterDocId != null) {
          await FirebaseFirestore.instance
              .collection('petSitter')
              .doc(petSitterDocId)
              .update(petSitterData);
        } else {
          await FirebaseFirestore.instance
              .collection('petSitter')
              .add(petSitterData);
        }
      } else if (!_isPetSitter && petSitterDocId != null) {
        await FirebaseFirestore.instance
            .collection('petSitter')
            .doc(petSitterDocId)
            .delete();
        petSitterDocId = null;
      }

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint("Error saving changes: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Failed to save changes: $e"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _checkStripeStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final callable = FirebaseFunctions.instance.httpsCallable('getPayoutStatus');
      final statusResult = await callable.call();
      final statusData = statusResult.data as Map<String, dynamic>;

      final payoutsEnabled = statusData['payoutsEnabled'] == true;
      final detailsSubmitted = statusData['detailsSubmitted'] == true;

      setState(() {
        _isStripeConnected = payoutsEnabled && detailsSubmitted;
      });

      if (petSitterDocId != null) {
        await FirebaseFirestore.instance
            .collection('petSitter')
            .doc(petSitterDocId)
            .update({'isStripeConnected': _isStripeConnected});
      }

    } catch (e) {
      debugPrint("⚠️ Error checking Stripe status: $e");
    }
  }

  Widget _buildProfileImage() {
    final user = context.read<UserProfileController>().currentUser;

    if (_removeProfileImage) {
      return const Icon(Icons.person, size: 80, color: Colors.black);
    }

    if (_pickedImageFile != null) {
      return ClipOval(
        child: Image.file(
          _pickedImageFile!,
          fit: BoxFit.cover,
          width: 140,
          height: 140,
        ),
      );
    }

    if (user?.photoUrl != null && user!.photoUrl!.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          user.photoUrl!,
          fit: BoxFit.cover,
          width: 140,
          height: 140,
        ),
      );
    }

    return const Icon(Icons.person, size: 80, color: Colors.black);
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<UserProfileController>();
    final user = controller.currentUser;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const CustomTopBar(title: "Edit Profile"),
          Expanded(
            child: controller.isLoading || user == null
                ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF0C1B4D)),
            )
                : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                  horizontal: 24.0, vertical: 16.0),
              child: _buildForm(user),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm(UserProfileModel user) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 16, left: 8),
            child: IconButton(
              icon: const Icon(Icons.arrow_back,
                  color: Color(0xFF0C1B4D), size: 28),
              onPressed: () => Navigator.pop(context),
            ),
          ),

          const SizedBox(height: 16),

          Center(
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                Container(
                  width: 140,
                  height: 140,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFF6C12F),
                  ),
                  child: _buildProfileImage(),
                ),
                IconButton(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.camera_alt, color: Colors.white),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: "Name",
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter your name';
              }
              return null;
            },
            autovalidateMode: AutovalidateMode.onUserInteraction,
          ),

          const SizedBox(height: 48),

          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              "Roles",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Volunteer', style: TextStyle(fontSize: 16)),
              // In the Volunteer Switch onChanged callback, replace the existing code with:

              Switch(
                value: _isVolunteer,
                onChanged: (val) async {
                  if (val) {
                    // Enabling volunteer mode - show consent dialog first
                    final controller = context.read<UserProfileController>();
                    final userId = controller.currentUser?.id;

                    if (userId == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('User ID not found'),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    // Show consent dialog
                    final userConsented = await controller.showLocationConsentDialog(context);

                    if (!userConsented) {
                      // User declined, don't enable volunteer mode
                      return;
                    }

                    setState(() => _isSaving = true);

                    final success = await controller.enableVolunteerMode(userId);

                    setState(() => _isSaving = false);

                    if (success) {
                      setState(() => _isVolunteer = true);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('❌ Failed to enable volunteer mode. Please check location permissions.'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  } else {
                    // Disabling volunteer mode
                    final controller = context.read<UserProfileController>();
                    final userId = controller.currentUser?.id;

                    if (userId != null) {
                      await controller.disableVolunteerMode(userId);
                    }

                    setState(() => _isVolunteer = false);
                  }
                },
                activeThumbColor: const Color(0xFF429FF2),
              ),
            ],
          ),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Pet Sitter', style: TextStyle(fontSize: 16)),
              Switch(
                value: _isPetSitter,
                onChanged: (val) {
                  if (!val && _isPetSitter && petSitterDocId != null) {
                    _showDisablePetSitterDialog();
                  } else {
                    setState(() {
                      _isPetSitter = val;
                      if (val && petSitterDocId == null) {
                        _loadPetSitterData();
                      }
                    });
                  }
                },
                activeThumbColor: const Color(0xFF429FF2),
              ),
            ],
          ),

          // Pet Sitter Form
          if (_isPetSitter) ...[
            const SizedBox(height: 32),
            const Divider(thickness: 2),
            const SizedBox(height: 24),

            const Text(
              "Pet Sitter Information",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            _buildWhiteContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Select Species *",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  if (isLoadingSpecies)
                    const CircularProgressIndicator()
                  else
                    ...speciesList.map((species) {
                      return CheckboxListTile(
                        title: Text(species),
                        value: selectedSpeciesNames.contains(species),
                        onChanged: (bool? value) {
                          setState(() {
                            if (value == true) {
                              selectedSpeciesNames.add(species);
                              speciesPriceControllers[species] = TextEditingController();
                              fieldErrors['Species'] = '';
                            } else {
                              selectedSpeciesNames.remove(species);
                              speciesPriceControllers[species]?.dispose();
                              speciesPriceControllers.remove(species);
                            }
                          });
                        },
                      );
                    }).toList(),

                  // "Other" checkbox
                  CheckboxListTile(
                    title: Text('Other', style: TextStyle(fontWeight: FontWeight.w500)),
                    value: _showOtherSpeciesField,
                    onChanged: _handleOtherSpeciesCheckbox,
                  ),

                  // Custom species input field
                  if (_showOtherSpeciesField)
                    Padding(
                      padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 8.0, bottom: 8.0),
                      child: TextField(
                        controller: _otherSpeciesController,
                        decoration: InputDecoration(
                          labelText: 'Specify animal type',
                          hintText: 'e.g., Parrot, Turtle',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          errorText: _otherSpeciesError.isNotEmpty ? _otherSpeciesError : null,
                          helperText: _otherSpeciesSuccess.isNotEmpty ? _otherSpeciesSuccess : null,
                          helperStyle: TextStyle(color: Colors.green, fontWeight: FontWeight.w500),
                        ),
                        onChanged: _validateOtherSpeciesRealtime,
                      ),
                    ),

                  // Show price field for validated custom species
                  if (_showOtherSpeciesField && _validatedOtherSpecies.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Price for $_validatedOtherSpecies: *',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 5),
                          TextField(
                            controller: speciesPriceControllers['__temp_other__'],
                            decoration: InputDecoration(
                              labelText: 'Enter price for $_validatedOtherSpecies',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              suffixText: 'SAR',
                              suffixStyle: TextStyle(color: Colors.black, fontWeight: FontWeight.w500),
                            ),
                            keyboardType: TextInputType.numberWithOptions(decimal: true),
                          ),
                        ],
                      ),
                    ),

                  if (fieldErrors['Species'] != null && fieldErrors['Species']!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(
                        fieldErrors['Species'] ?? '',
                        style: TextStyle(color: Colors.red, fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            if (selectedSpeciesNames.isNotEmpty)
              _buildWhiteContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Price per Day for Each Species *",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    ...selectedSpeciesNames.map((species) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Price for $species: *",
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 5),
                          TextField(
                            controller: speciesPriceControllers[species],
                            decoration: InputDecoration(
                              labelText: 'Enter price for $species',
                              filled: true,
                              fillColor: Colors.white,
                              errorText: priceErrors[species]?.isNotEmpty == true
                                  ? priceErrors[species]
                                  : null,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              suffixText: 'SAR',
                              suffixStyle: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            keyboardType: TextInputType.numberWithOptions(decimal: true),
                            onChanged: (value) {
                              if (value.isNotEmpty) {
                                setState(() {
                                  priceErrors[species] = '';
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 15),
                        ],
                      );
                    }),
                  ],
                ),
              ),

            const SizedBox(height: 20),

            _buildWhiteContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Select Your Neighborhood *",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: isLoadingNeighborhoods ? null : () => _showNeighborhoodSelector(context),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        suffixIcon: isLoadingNeighborhoods
                            ? Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                            : Icon(Icons.arrow_drop_down),
                      ),
                      child: Text(
                        isLoadingNeighborhoods
                            ? 'Loading neighborhoods...'
                            : _districtController.text.isEmpty
                            ? 'Select neighborhood'
                            : _districtController.text,
                        style: TextStyle(
                          color: _districtController.text.isEmpty || isLoadingNeighborhoods
                              ? Colors.grey
                              : Colors.black,
                        ),
                      ),
                    ),
                  ),
                  if (fieldErrors['Neighborhood'] != null && fieldErrors['Neighborhood']!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(
                        fieldErrors['Neighborhood'] ?? '',
                        style: TextStyle(color: Colors.red, fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            _buildWhiteContainer(
              child: SwitchListTile(
                title: Text("Available for Boarding"),
                value: _isAvailable,
                onChanged: (value) {
                  setState(() {
                    _isAvailable = value;
                  });
                },
                activeColor: Color(0xFF429FF2),
              ),
            ),

            const SizedBox(height: 20),

            Center(
              child: ElevatedButton.icon(
                onPressed: () async {
                  final user = FirebaseAuth.instance.currentUser;
                  if (user == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('No user logged in'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  setState(() => _isSaving = true);

                  try {
                    final createAccountCallable = FirebaseFunctions.instance.httpsCallable('createConnectAccountIfNeeded');
                    final createAccountResult = await createAccountCallable.call();
                    final accountData = createAccountResult.data as Map<String, dynamic>?;

                    final stripeAccountId = accountData?['accountId'] as String?;
                    if (stripeAccountId != null && stripeAccountId.isNotEmpty) {
                      final saveCallable = FirebaseFunctions.instance.httpsCallable('saveStripeAccountId');
                      await saveCallable.call({'stripeAccountId': stripeAccountId});
                    }

                    final createLinkCallable = FirebaseFunctions.instance.httpsCallable('createOnboardingLink');
                    final result = await createLinkCallable.call({
                      'refreshUrl': 'https://refq-e43ce.web.app/stripe-refresh',
                      'returnUrl': 'https://refq-e43ce.web.app/stripe-success',
                    });

                    final data = result.data as Map<String, dynamic>;
                    final onboardingUrl = data['url'] as String?;

                    if (onboardingUrl == null || onboardingUrl.isEmpty) {
                      throw Exception('No onboarding URL returned');
                    }

                    setState(() => _isSaving = false);

                    final resultFromWebView = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StripeWebViewPage(url: onboardingUrl),
                      ),
                    );

                    if (resultFromWebView == true) {
                      final callable = FirebaseFunctions.instance.httpsCallable('getPayoutStatus');
                      final statusResult = await callable.call();
                      final statusData = statusResult.data as Map<String, dynamic>;

                      final payoutsEnabled = statusData['payoutsEnabled'] == true;
                      final detailsSubmitted = statusData['detailsSubmitted'] == true;

                      setState(() {
                        _isStripeConnected = payoutsEnabled && detailsSubmitted;
                      });

                      if (_isStripeConnected) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('✅ Stripe account connected successfully!'),
                            backgroundColor: Colors.green,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Stripe account not yet fully connected.'),
                            backgroundColor: Colors.orange,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    }
                  } catch (e) {
                    setState(() => _isSaving = false);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Failed to connect Stripe: ${e.toString()}'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                },
                icon: Icon(
                  _isStripeConnected ? Icons.check_circle : Icons.link,
                  color: Colors.white,
                ),
                label: Text(
                  _isStripeConnected
                      ? 'Stripe Account Connected'
                      : 'Connect Stripe Account',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                  _isStripeConnected ? Colors.green : const Color(0xFF429FF2),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 32),

          Center(
            child: SizedBox(
              width: 160,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveChanges,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0C1B4D),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isSaving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                  'Save',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
              ),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildWhiteContainer({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.grey[300]!),
        ),
        padding: const EdgeInsets.all(16.0),
        child: child,
      ),
    );
  }
}