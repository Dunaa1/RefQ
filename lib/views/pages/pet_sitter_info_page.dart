import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:ui';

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

  String userName = '';
  List<String> speciesList = [];
  List<String> selectedSpeciesNames = [];
  Map<String, TextEditingController> speciesPriceControllers = {};
  Map<String, String> priceErrors = {};
  Map<String, String> fieldErrors = {};

  List<String> neighborhoods = [
    'Al Rabee', 'Al Nada', 'Al Sahafa', 'Al Nargis', 'Al Arid', 'Al Nafl',
    'Al Aqiq', 'Al Wadi', 'Al Ghadeer', 'Al Yasmeen', 'Al Falah', 'Banban',
    'Al Qurwan', 'Hittin', 'Al Muqla', 'Al Rawda', 'Al Rimal', 'Al Munisia',
    'Qurtubah', 'Al Janadriyah', 'Al Qadisiyah', 'Al Yarmouk', 'Gurnata',
    'Ashbilyah', 'Al Hamra', 'Al Naseem', 'Al Nazim', 'Al Shamisi', 'Al Foota',
    'Al Aleesha', 'Al Malz', 'Al Wizarat', 'Al Suleimaniyah', 'Al Muqbar',
    'Al Mazahmiya', 'Al Sahlah', 'Al Khalij', 'Al Mansourah', 'Al Azizia',
    'Al Olaya', 'Al Mukayliah', 'Al Safa', 'Al Munera', 'Al Khobar', 'Al Manar',
    'Al Dawadmi', 'Al Saidah', 'Al Ha’ir', 'Al Mojammaa', 'Al Salam', 'Al Arid',
    'Al Wahda', 'Al Huda', 'Al Ghazalah', 'Al Batha', 'Al Shifa', 'Al Khayalah',
    'Al Faisaliah', 'Al Hijaz', 'Al Tilal', 'Al Jazeera', 'Al Mutamar', 'Al Zahra',
    'Al Koraymat', 'Al Balad', 'Al Muhandiseen', 'Al Muayad', 'Al Salaheya',
    'Al Ajman', 'Al Quwa’ah', 'Al Sayida', 'Al ‘Aali', 'Al Majd', 'Al ‘Adiyat',
    'Al Shuaibah', 'Al ‘Ishah', 'Al ‘Alam', 'Al Dhahran', 'Al Shamiah', 'Al Jubaylah',
    'Al Shuqbah', 'Al Dhaher', 'Al Jawf', 'Al Khurayjat', 'Al Tadawil', 'Al ‘Anbariyah',
    'Al Ahsa', 'Al Madaniyah', 'Al Muhammadiah', 'Al Sharaf', 'Al Hadiqah', 'Al Wadiyah',
    'Al Qasim', 'Al Riyadh Al Jadidah', 'Al Tahama', 'Al Nahdah', 'Al Qaryah',
    'Al Saadah', 'Al Sham', 'Al Rahmaniah', 'Al Saadiyah', 'Al Bawadi', 'Al ‘Oud',
    'Al Khawajah', 'Al Batinah', 'Al Jara’ah', 'Al Massah', 'Al Jalah', 'Al Wajh',
    'Al Bayadah', 'Al Suhaylah', 'Al Rubay’ah', 'Al ‘Izah', 'Al Dhaybi', 'Al Khalidiah',
    'Al ‘Aliyah', 'Al ‘Afa', 'Al Murayjah', 'Al Sahab', 'Al Manshiyah', 'Al Mubarakah',
    'Al Matar', 'Al Sabr', 'Al ‘Afwa', 'Al Mudhailbah', 'Al Ras', 'Al Sayyidah',
    'Al Math’iyah', 'Al Hurayth', 'Al Rahmaniya', 'Al Fayha', 'Al Silah', 'Al Mabatah' , 'Al Rayan'
  ];

  List<String> filteredNeighborhoods = [];
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _sortNeighborhoods();
    filteredNeighborhoods = neighborhoods;
    _fetchUserData();
    _fetchSpeciesData();
    _searchController.addListener(_filterNeighborhoods);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _districtController.dispose();
    speciesPriceControllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  void _sortNeighborhoods() {
    neighborhoods.sort((a, b) {
      String aChar = a.length >= 3 ? a[2].toLowerCase() : a.toLowerCase();
      String bChar = b.length >= 3 ? b[2].toLowerCase() : b.toLowerCase();
      return aChar.compareTo(bChar);
    });
  }

  void _filterNeighborhoods() {
    String query = _searchController.text.toLowerCase().replaceAll(' ', ''); // Remove spaces for comparison
    setState(() {
      if (query.isEmpty) {
        filteredNeighborhoods = neighborhoods;
      } else {
        filteredNeighborhoods = neighborhoods
            .where((neighborhood) =>
            neighborhood.toLowerCase().replaceAll(' ', '').contains(query)) // Remove spaces in neighborhood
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
                              SizedBox(width: 48), // Balance the close button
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
                                String query = value.toLowerCase().replaceAll(' ', ''); // Remove spaces
                                if (query.isEmpty) {
                                  localFilteredNeighborhoods = neighborhoods;
                                } else {
                                  localFilteredNeighborhoods = neighborhoods
                                      .where((neighborhood) =>
                                      neighborhood.toLowerCase().replaceAll(' ', '').contains(query)) // Remove spaces in neighborhood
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
                      child: ListView.builder(
                        controller: scrollController,
                        itemCount: localFilteredNeighborhoods.length,
                        itemBuilder: (context, index) {
                          final neighborhood = localFilteredNeighborhoods[index];
                          final isSelected = _districtController.text == neighborhood;
                          return Container(
                            color: Colors.white, // Set background color of the list item to white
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
    setState(() {
      userName = 'John Doe'; // This can be replaced with the actual user name if needed
    });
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

    valid &= _validateRequiredField(neighborhood, 'Neighborhood');
    for (var species in selectedSpeciesNames) {
      String priceText = speciesPriceControllers[species]?.text ?? '';
      if (!_validatePrice(priceText)) {
        setState(() {
          priceErrors[species] = 'Please enter a valid price (numbers only).';
        });
        valid = false;
      } else {
        setState(() {
          priceErrors[species] = '';
        });
      }
    }

    if (!valid) {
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
      // Convert to double instead of keeping as string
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
                              } else {
                                selectedSpeciesNames.remove(species);
                                speciesPriceControllers.remove(species);
                              }
                            });
                          },
                        );
                      }).toList(),
                    if (fieldErrors['Species'] != null)
                      Text(fieldErrors['Species'] ?? '', style: TextStyle(color: Colors.red)),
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
                          Text("Price for $species:", style: const TextStyle(fontSize: 14, color: black)),
                          TextField(
                            controller: speciesPriceControllers[species],
                            decoration: InputDecoration(
                              labelText: 'Enter price for $species',
                              filled: true,
                              fillColor: Colors.white,
                              errorText: priceErrors[species],
                            ),
                            keyboardType: TextInputType.numberWithOptions(decimal: true),
                          ),
                          const SizedBox(height: 10),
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

                    // Clickable field to open neighborhood selector
                    InkWell(
                      onTap: () => _showNeighborhoodSelector(context),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          suffixIcon: Icon(Icons.arrow_drop_down),
                        ),
                        child: Text(
                          _districtController.text.isEmpty
                              ? 'Select neighborhood'
                              : _districtController.text,
                          style: TextStyle(
                            color: _districtController.text.isEmpty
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

              SwitchListTile(
                title: Text("Available for Boarding *", style: TextStyle(color: black)),
                value: isAvailable,
                onChanged: (value) {
                  setState(() {
                    isAvailable = value;
                  });
                },
                activeColor: black,
              ),

              const SizedBox(height: 20),

              Padding(
                padding: const EdgeInsets.only(bottom: 60),
                child: Center(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      gradient: LinearGradient(
                        colors: [Color(0xFF000080), Color(0xFF1E3A8A)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: ElevatedButton(
                      onPressed: _savePetSitterInfo,
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 12, horizontal: 32),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        elevation: 5,
                        backgroundColor: Colors.transparent,
                      ),
                      child: const Text("Save Info", style: TextStyle(color: Colors.white)),
                    ),
                  ),
                ),
              ),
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
