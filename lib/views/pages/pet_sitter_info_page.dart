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
  bool isAvailable = false;
  bool _isSaving = false;
  bool _isStripeConnected = false;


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

      // Sort neighborhoods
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
                    // Header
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
                          // Search Bar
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
                    // List of neighborhoods with white background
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
      // Fetch user data from Firestore using the userId
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users') // Replace 'users' with your actual collection name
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
            userName = 'User'; // Fallback if name field doesn't exist
          });
        }
      } else {
        setState(() {
          userName = 'User'; // Fallback if document doesn't exist
        });
      }
    } catch (e) {
      print('Error fetching user data: $e');
      setState(() {
        userName = 'User'; // Fallback on error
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
    final String neighborhood = _districtController.text.trim();

    bool valid = true;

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
        // Check if price is greater than 0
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
      // Scroll to show errors if needed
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
                                // Clear error when user selects a species
                                fieldErrors['Species'] = '';
                              } else {
                                selectedSpeciesNames.remove(species);
                                speciesPriceControllers.remove(species);
                              }
                            });
                          },
                        );
                      }).toList(),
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
                              // Clear error when user starts typing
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
                    // Connect Stripe Button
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
                            // 1. Create Stripe account if needed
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

                            // 2. Create onboarding link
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

                            // 3. Open WebView directly
                            final resultFromWebView = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => StripeWebViewPage(url: onboardingUrl),
                              ),
                            );

                            // 4. Check payout status after returning
                            if (resultFromWebView == true) {
                              final callable = FirebaseFunctions.instance
                                  .httpsCallable('getPayoutStatus');
                              final statusResult = await callable.call();
                              final statusData =
                              statusResult.data as Map<String, dynamic>;

                          final payoutsEnabled = statusData['payoutsEnabled'] == true;
                          final detailsSubmitted = statusData['detailsSubmitted'] == true;

                        // ✅ تأكد أن الحساب فعلاً مفعّل بالكامل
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

                    // Save Info Button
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

              // Extra scroll space at the bottom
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