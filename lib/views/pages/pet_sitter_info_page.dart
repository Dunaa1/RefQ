import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:refq_app/views/pages/stripe_webview_page.dart';


class PetSitterInfoPage extends StatefulWidget {
  final String userId;

  const PetSitterInfoPage({Key? key, required this.userId}) : super(key: key);

  @override
  State<PetSitterInfoPage> createState() => _PetSitterInfoPageState();
}

class _PetSitterInfoPageState extends State<PetSitterInfoPage> {
  final TextEditingController _districtController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _otherSpeciesController = TextEditingController();
  bool isAvailable = false;
  bool _isSaving = false;
  bool _isStripeConnected = false;
  bool _showOtherSpeciesField = false;
  String _otherSpeciesError = '';
  String _otherSpeciesSuccess = '';
  String _validatedOtherSpecies = '';

  String userName = '';
  List<String> speciesList = [];
  List<String> selectedSpeciesNames = [];
  Map<String, TextEditingController> speciesPriceControllers = {};
  Map<String, String> priceErrors = {};
  Map<String, String> fieldErrors = {};

  List<String> neighborhoods = [];
  List<String> filteredNeighborhoods = [];
  bool isLoading = false;
  bool isLoadingNeighborhoods = false;

  // Common animal names for validation
  final List<String> commonAnimals = [
    'dog', 'cat', 'bird', 'fish', 'rabbit', 'hamster', 'guinea pig',
    'ferret', 'turtle', 'snake', 'lizard', 'parrot', 'canary', 'horse',
    'goat', 'sheep', 'chicken', 'duck', 'goose', 'mouse', 'rat',
    'chinchilla', 'hedgehog', 'iguana', 'gecko', 'frog', 'salamander'
  ];

  final List<String> notAnimals = [
    'table', 'chair', 'car', 'house', 'book', 'phone', 'computer',
    'pen', 'paper', 'door', 'window', 'wall', 'floor', 'ceiling'
  ];

  @override
  void initState() {
    super.initState();
    _fetchUserData();
    _fetchSpeciesData();
    _fetchNeighborhoods();
    _searchController.addListener(_filterNeighborhoods);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _districtController.dispose();
    _otherSpeciesController.dispose();
    speciesPriceControllers.values.forEach((controller) => controller.dispose());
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

  void _filterNeighborhoods() {
    String query = _searchController.text.toLowerCase().replaceAll(' ', '');
    setState(() {
      if (query.isEmpty) {
        filteredNeighborhoods = neighborhoods;
      } else {
        filteredNeighborhoods = neighborhoods
            .where((neighborhood) =>
            neighborhood.toLowerCase().replaceAll(' ', '').contains(query))
            .toList();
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

  Future<void> _fetchUserData() async {
    try {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .get();

      if (userDoc.exists) {
        var userData = userDoc.data() as Map<String, dynamic>?;
        if (userData != null && userData['name'] != null) {
          setState(() {
            userName = userData['name'].toString();
          });
        } else {
          setState(() {
            userName = 'User';
          });
        }
      } else {
        setState(() {
          userName = 'User';
        });
      }
    } catch (e) {
      print('Error fetching user data: $e');
      setState(() {
        userName = 'User';
      });
    }
  }

  Future<void> _fetchSpeciesData() async {
    setState(() {
      isLoading = true;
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error loading species: $e')));
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void _validateOtherSpeciesRealtime(String value) {
    value = value.trim();

    if (value.isEmpty) {
      setState(() {
        _otherSpeciesError = '';
        _otherSpeciesSuccess = '';
        _validatedOtherSpecies = '';
        // Remove the price controller if it exists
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

      // Create a temporary price controller if it doesn't exist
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

        // Remove temporary price controller
        if (speciesPriceControllers.containsKey('__temp_other__')) {
          speciesPriceControllers['__temp_other__']?.dispose();
          speciesPriceControllers.remove('__temp_other__');
        }

        // Remove any custom species from selected list
        selectedSpeciesNames.removeWhere((species) =>
        !speciesList.contains(species) && species != 'Other'
        );
      }
    });
  }

  bool _validatePrice(String price) {
    final regex = RegExp(r'^\d+(\.\d+)?$');
    return regex.hasMatch(price) && price.isNotEmpty;
  }

  bool _validateRequiredField(String value, String fieldName) {
    if (value.isEmpty) {
      setState(() {
        fieldErrors[fieldName] = '$fieldName is required.';
      });
      return false;
    } else {
      setState(() {
        fieldErrors[fieldName] = '';
      });
      return true;
    }
  }

  Future<void> _savePetSitterInfo() async {
    if (!_isStripeConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ Please connect your Stripe account before saving.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    final String neighborhood = _districtController.text.trim();

    bool valid = true;

    // Handle "Other" species if valid
    if (_showOtherSpeciesField && _validatedOtherSpecies.isNotEmpty) {
      // Add the validated species to the list
      if (!selectedSpeciesNames.contains(_validatedOtherSpecies)) {
        selectedSpeciesNames.add(_validatedOtherSpecies);

        // Move the temporary price controller to the actual species
        if (speciesPriceControllers.containsKey('__temp_other__')) {
          speciesPriceControllers[_validatedOtherSpecies] = speciesPriceControllers['__temp_other__']!;
          speciesPriceControllers.remove('__temp_other__');
        } else {
          speciesPriceControllers[_validatedOtherSpecies] = TextEditingController();
        }

        // Add the new species to Firestore 'type' collection
        try {
          await FirebaseFirestore.instance.collection('type').add({
            'species': _validatedOtherSpecies,
          });
          print('New species added to type collection: $_validatedOtherSpecies');
        } catch (e) {
          print('Error adding species to type collection: $e');
          // Don't stop the save process if this fails
        }
      }
    } else if (_showOtherSpeciesField && _otherSpeciesController.text.trim().isNotEmpty) {
      // There's text but it's not validated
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

    valid &= _validateRequiredField(neighborhood, 'Neighborhood');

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
          content: Text('Please fix all errors before submitting.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    Map<String, dynamic> petSitterData = {
      'allowed_species': selectedSpeciesNames,
      'availability': isAvailable,
      'district_of_residence': neighborhood,
      'price_of_pet_day': _getSpeciesPrices(),
      'user_id': widget.userId,
      'average_rating': 0.0,
      'total_ratings': 0,
    };

    try {
      await FirebaseFirestore.instance.collection('petSitter').add(petSitterData);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Pet sitter info saved successfully!')));
      Navigator.pop(context);
    } catch (e) {
      print('Error saving pet sitter data: $e');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error saving data: $e')));
    }
  }

  Map<String, dynamic> _getSpeciesPrices() {
    Map<String, dynamic> prices = {};
    selectedSpeciesNames.forEach((species) {
      String priceText = speciesPriceControllers[species]?.text ?? '0';
      priceText = priceText.replaceAll(RegExp(r'[^0-9.]'), '');
      double priceValue = double.tryParse(priceText) ?? 0.0;
      prices[species] = priceValue;
    });
    return prices;
  }

  @override
  Widget build(BuildContext context) {
    const Color black = Colors.black;

    return Scaffold(
      appBar: AppBar(
        title: Text('Pet Sitter Info', style: TextStyle(color: black)),
        backgroundColor: Color(0xFFC2EBFF),
      ),
      backgroundColor: Color(0xFFC2EBFF),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Hi, $userName!", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: black)),
              const SizedBox(height: 20),

              _buildWhiteContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Select Species *", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: black)),
                    const SizedBox(height: 10),
                    if (isLoading)
                      const CircularProgressIndicator()
                    else
                      ...speciesList.map((species) {
                        return CheckboxListTile(
                          title: Text(species, style: TextStyle(color: black)),
                          value: selectedSpeciesNames.contains(species),
                          onChanged: (bool? value) {
                            setState(() {
                              if (value == true) {
                                selectedSpeciesNames.add(species);
                                speciesPriceControllers[species] = TextEditingController();
                                fieldErrors['Species'] = '';
                              } else {
                                selectedSpeciesNames.remove(species);
                                speciesPriceControllers.remove(species);
                              }
                            });
                          },
                        );
                      }).toList(),

                    // "Other" checkbox
                    CheckboxListTile(
                      title: Text('Other', style: TextStyle(color: black, fontWeight: FontWeight.w500)),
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
                            fillColor: Colors.grey[50],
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
                              style: TextStyle(fontSize: 14, color: black, fontWeight: FontWeight.w500),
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
                        child: Text(fieldErrors['Species'] ?? '', style: TextStyle(color: Colors.red, fontSize: 12)),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              _buildWhiteContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Price per Day for Each Species *", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: black)),
                    const SizedBox(height: 10),
                    ...selectedSpeciesNames.map((species) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Price for $species: *", style: const TextStyle(fontSize: 14, color: black, fontWeight: FontWeight.w500)),
                          const SizedBox(height: 5),
                          TextField(
                            controller: speciesPriceControllers[species],
                            decoration: InputDecoration(
                              labelText: 'Enter price for $species',
                              filled: true,
                              fillColor: Colors.white,
                              errorText: priceErrors[species]?.isNotEmpty == true ? priceErrors[species] : null,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              suffixText: 'SAR',
                              suffixStyle: TextStyle(color: Colors.black, fontWeight: FontWeight.w500),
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
                    }).toList(),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              _buildWhiteContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Select Your Neighborhood *", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: black)),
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
                                : black,
                          ),
                        ),
                      ),
                    ),
                    if (fieldErrors['Neighborhood'] != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(fieldErrors['Neighborhood'] ?? '', style: TextStyle(color: Colors.red)),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              _buildWhiteContainer(
                child: SwitchListTile(
                  title: Text("Available for Boarding *", style: TextStyle(color: black, fontSize: 16, fontWeight: FontWeight.w600)),
                  value: isAvailable,
                  onChanged: (value) {
                    setState(() {
                      isAvailable = value;
                    });
                  },
                  activeColor: Color(0xFF000080),
                ),
              ),

              const SizedBox(height: 20),

              const SizedBox(height: 30),

              Center(
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 48,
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
                            final createAccountCallable = FirebaseFunctions.instance
                                .httpsCallable('createConnectAccountIfNeeded');
                            final createAccountResult = await createAccountCallable.call();
                            final accountData =
                            createAccountResult.data as Map<String, dynamic>?;

                            final stripeAccountId = accountData?['accountId'] as String?;
                            if (stripeAccountId != null && stripeAccountId.isNotEmpty) {
                              final saveCallable = FirebaseFunctions.instance
                                  .httpsCallable('saveStripeAccountId');
                              await saveCallable.call({'stripeAccountId': stripeAccountId});
                            }

                            final createLinkCallable = FirebaseFunctions.instance
                                .httpsCallable('createOnboardingLink');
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
                              final callable = FirebaseFunctions.instance
                                  .httpsCallable('getPayoutStatus');
                              final statusResult = await callable.call();
                              final statusData =
                              statusResult.data as Map<String, dynamic>;

                              final payoutsEnabled = statusData['payoutsEnabled'] == true;
                              final detailsSubmitted = statusData['detailsSubmitted'] == true;

                              setState(() {
                                _isStripeConnected = payoutsEnabled && detailsSubmitted;
                              });

                              if (_isStripeConnected) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content:
                                    Text('✅ Stripe account connected successfully!'),
                                    backgroundColor: Colors.green,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content:
                                    Text('Stripe account not yet fully connected.'),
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
                                content:
                                Text('Failed to connect Stripe: ${e.toString()}'),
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
                          padding:
                          const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _savePetSitterInfo,
                        style: ElevatedButton.styleFrom(
                          padding:
                          const EdgeInsets.symmetric(vertical: 12, horizontal: 32),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          elevation: 5,
                          backgroundColor: const Color(0xFF000080),
                        ),
                        child: const Text(
                          "Save Info",
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }


  Widget _buildWhiteContainer({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, spreadRadius: 1)],
        ),
        padding: const EdgeInsets.all(16.0),
        child: child,
      ),
    );
  }
}