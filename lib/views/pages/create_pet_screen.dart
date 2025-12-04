import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'dart:async';

import 'package:refq_app/views/pages/pet_validators.dart';
import 'package:refq_app/data/theme_colors.dart';
import 'package:refq_app/views/pages/pets_repository.dart';
import 'package:refq_app/views/pages/pet_form_controller.dart';
import 'package:refq_app/views/pages/photo_picker_widget.dart';

class CreatePetScreen extends StatelessWidget {
  const CreatePetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PetFormController(PetsRepository()),
      child: const _CreatePetView(),
    );
  }
}

class _CreatePetView extends StatefulWidget {
  const _CreatePetView();

  @override
  State<_CreatePetView> createState() => _CreatePetViewState();
}

class _CreatePetViewState extends State<_CreatePetView> {
  final formKey = GlobalKey<FormState>();

  late final TextEditingController nameController;
  late final TextEditingController ageController;
  late final TextEditingController weightController;
  late final TextEditingController customSpeciesController;

  // Cache the species list
  List<String>? _speciesList;
  bool _isLoadingSpecies = true;
  bool _showCustomSpeciesField = false;
  String? _selectedSpecies;
  String _customSpeciesError = '';
  String _customSpeciesSuccess = '';
  String _validatedCustomSpecies = '';

  // Debounce timer for AI validation
  Timer? _debounce;
  bool _isValidatingWithAI = false;

  // Validation lists
  final List<String> notAnimals = [
    'table', 'chair', 'car', 'house', 'book', 'phone', 'computer',
    'pen', 'paper', 'door', 'window', 'wall', 'floor', 'ceiling',
    'desk', 'laptop', 'keyboard', 'monitor', 'screen', 'tv'
  ];

  @override
  void initState() {
    super.initState();
    final c = context.read<PetFormController>();
    nameController = TextEditingController(text: c.name);
    ageController = TextEditingController(text: c.ageMonths);
    weightController = TextEditingController(text: c.weight);
    customSpeciesController = TextEditingController();

    // Load species once
    _loadSpecies();
  }

  Future<void> _loadSpecies() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('type').get();
      final species = snapshot.docs
          .map((doc) => (doc.data()['species']?.toString() ?? ''))
          .where((s) => s.isNotEmpty)
          .toList();

      // Add "Other" option
      species.add('Other');

      if (mounted) {
        setState(() {
          _speciesList = species;
          _isLoadingSpecies = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _speciesList = ['Other'];
          _isLoadingSpecies = false;
        });
      }
    }
  }

  void _validateCustomSpeciesRealtime(String value) {
    // Cancel previous debounce timer
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    value = value.trim();

    // Clear everything if empty
    if (value.isEmpty) {
      setState(() {
        _customSpeciesError = '';
        _customSpeciesSuccess = '';
        _validatedCustomSpecies = '';
        _isValidatingWithAI = false;
      });
      return;
    }

    String lowerValue = value.toLowerCase();
    String capitalizedValue = value[0].toUpperCase() + value.substring(1).toLowerCase();

    // ========================================
    // INSTANT VALIDATIONS (No debounce needed)
    // ========================================

    // Check if it's already in the main species list
    if (_speciesList != null && _speciesList!.any((s) => s.toLowerCase() == lowerValue && s != 'Other')) {
      // Find the exact match to show proper capitalization
      final existingSpecies = _speciesList!.firstWhere(
            (s) => s.toLowerCase() == lowerValue && s != 'Other',
        orElse: () => capitalizedValue,
      );
      setState(() {
        _customSpeciesError = 'already_in_list'; // Special flag
        _customSpeciesSuccess = '💡 "$existingSpecies" is already available in the dropdown above';
        _validatedCustomSpecies = '';
        _isValidatingWithAI = false;
      });
      return;
    }

    // Check if it's clearly not an animal
    if (notAnimals.contains(lowerValue)) {
      setState(() {
        _customSpeciesError = 'not_animal';
        _customSpeciesSuccess = '';
        _validatedCustomSpecies = '';
        _isValidatingWithAI = false;
      });
      return;
    }

    // Basic validation: should contain only letters and spaces
    if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(value)) {
      setState(() {
        _customSpeciesError = 'invalid_characters';
        _customSpeciesSuccess = '';
        _validatedCustomSpecies = '';
        _isValidatingWithAI = false;
      });
      return;
    }

    // Minimum length check
    if (value.length < 2) {
      setState(() {
        _customSpeciesError = 'too_short';
        _customSpeciesSuccess = '';
        _validatedCustomSpecies = '';
        _isValidatingWithAI = false;
      });
      return;
    }

    // ========================================
    // SHOW "TYPING..." INDICATOR
    // User is still typing - don't validate yet
    // ========================================
    setState(() {
      _customSpeciesError = '';
      _customSpeciesSuccess = '⌨️ Keep typing...';
      _validatedCustomSpecies = '';
      _isValidatingWithAI = false;
    });

    // ========================================
    // DEBOUNCED AI VALIDATION
    // Wait 2.5 seconds after user STOPS typing
    // ========================================
    _debounce = Timer(const Duration(milliseconds: 2500), () async {
      // Now show loading state
      if (mounted) {
        setState(() {
          _customSpeciesError = '';
          _customSpeciesSuccess = '🔍 Checking if this is a real animal...';
          _validatedCustomSpecies = '';
          _isValidatingWithAI = true;
        });
      }

      await _validateWithCloudFunction(capitalizedValue);
    });
  }

  Future<void> _validateWithCloudFunction(String species) async {
    try {
      print('🔍 Validating species with Cloud Function: $species');

      final HttpsCallable callable = FirebaseFunctions.instance
          .httpsCallable('validatePetType');

      final result = await callable.call(<String, dynamic>{
        'petType': species,
      });

      print('✅ Cloud Function response: ${result.data}');

      if (!mounted) return;

      final isValid = result.data['isValid'] ?? false;
      final message = result.data['message'] ?? '';

      if (isValid) {
        setState(() {
          _customSpeciesError = '';
          _customSpeciesSuccess = '✓ Perfect! "$species" is a valid animal';
          _validatedCustomSpecies = species;
          _isValidatingWithAI = false;
        });
      } else {
        setState(() {
          _customSpeciesError = 'ai_rejected';
          _customSpeciesSuccess = '';
          _validatedCustomSpecies = '';
          _isValidatingWithAI = false;
        });
      }
    } catch (e) {
      print('❌ Error calling Cloud Function: $e');

      if (!mounted) return;

      setState(() {
        _customSpeciesError = 'network_error';
        _customSpeciesSuccess = '';
        _validatedCustomSpecies = '';
        _isValidatingWithAI = false;
      });
    }
  }

  // Helper method to get user-friendly error messages
  String _getErrorMessage(String errorCode) {
    switch (errorCode) {
      case 'already_in_list':
        return ''; // Message shown in success field instead
      case 'not_animal':
        return 'Hmm, that looks like an object. Try an animal name like "Parrot" or "Rabbit"';
      case 'invalid_characters':
        return 'Please use only letters (A-Z) for the animal name';
      case 'too_short':
        return 'Animal name should be at least 2 letters';
      case 'ai_rejected':
        return 'We couldn\'t recognize this as an animal. Try a different name?';
      case 'network_error':
        return 'Connection issue. Please check your internet and try again';
      default:
        return 'Please enter a valid animal name';
    }
  }

  Future<void> _saveCustomSpeciesToDatabase(String customSpecies) async {
    try {
      // Check if species already exists
      final querySnapshot = await FirebaseFirestore.instance
          .collection('type')
          .where('species', isEqualTo: customSpecies)
          .get();

      // Only add if it doesn't exist
      if (querySnapshot.docs.isEmpty) {
        await FirebaseFirestore.instance.collection('type').add({
          'species': customSpecies,
          'addedAt': FieldValue.serverTimestamp(),
        });
        print('✅ Added new species to database: $customSpecies');
      }
    } catch (e) {
      print('Error saving custom species: $e');
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    nameController.dispose();
    ageController.dispose();
    weightController.dispose();
    customSpeciesController.dispose();
    super.dispose();
  }

  void savePet(BuildContext context, PetFormController c) async {
    final ok = formKey.currentState?.validate() ?? false;
    if (!ok) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.red,
            content: Row(
              children: const [
                Icon(Icons.error_outline, color: Colors.white),
                SizedBox(width: 8),
                Text(
                  'Please fix the highlighted fields',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
        );
      }
      return;
    }

    // Check if still validating with AI
    if (_isValidatingWithAI) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.orange,
            content: Row(
              children: const [
                Icon(Icons.hourglass_empty, color: Colors.white),
                SizedBox(width: 8),
                Text(
                  'Please wait for AI validation to complete...',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
        );
      }
      return;
    }

    // If "Other" was selected and custom species was entered
    if (_showCustomSpeciesField && _validatedCustomSpecies.isNotEmpty) {
      // Save the validated custom species to database
      await _saveCustomSpeciesToDatabase(_validatedCustomSpecies);
      // Update the controller with the custom species
      c.updateSpecies(_validatedCustomSpecies);
    } else if (_showCustomSpeciesField && customSpeciesController.text.trim().isNotEmpty) {
      // There's text but it's not validated
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.red,
            content: Row(
              children: [
                Icon(Icons.error_outline, color: Colors.white),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _customSpeciesError.isNotEmpty
                        ? _getErrorMessage(_customSpeciesError)
                        : 'Please enter a valid animal name and wait for validation',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        );
      }
      return;
    }

    final id = await context.read<PetFormController>().save();
    if (id != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.green,
          content: Row(
            children: const [
              Icon(Icons.check_circle_outline, color: Colors.white),
              SizedBox(width: 8),
              Text(
                'Pet Profile Created',
                style: TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      );

      Navigator.of(context).pop(true);
    } else if (c.errors.isNotEmpty && context.mounted) {
      final msg = c.errors.values.first;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<PetFormController>();

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Colors.black26),
    );

    return Scaffold(
      backgroundColor: ThemeColors.lighterBlue,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Create Pet',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              right: -80,
              bottom: -40,
              child: Container(
                width: 240,
                height: 240,
                decoration: const BoxDecoration(
                  color: ThemeColors.lighterBlue,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Container(
                decoration: BoxDecoration(
                  color: ThemeColors.lighterBlue,
                  borderRadius: BorderRadius.circular(28),
                ),
                padding: const EdgeInsets.all(18),
                child: Container(
                  decoration: BoxDecoration(
                    color: ThemeColors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                  child: AutofillGroup(
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        inputDecorationTheme: InputDecorationTheme(
                          border: inputBorder,
                          enabledBorder: inputBorder,
                          focusedBorder: inputBorder.copyWith(
                            borderSide: const BorderSide(
                                color: ThemeColors.primaryBlue),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                      ),
                      child: Form(
                        key: formKey,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Pet Name
                            _Field(
                              label: 'Pet Name *',
                              error: c.errors['name'],
                              child: TextFormField(
                                controller: nameController,
                                onChanged: c.updateName,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(hintText: ''),
                                validator: PetValidators.validateName,
                              ),
                            ),

                            // Species
                            _Field(
                              label: 'Species *',
                              error: c.errors['species'],
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _isLoadingSpecies
                                      ? const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(16.0),
                                      child: CircularProgressIndicator(),
                                    ),
                                  )
                                      : DropdownButtonFormField<String>(
                                    isExpanded: true,
                                    value: _selectedSpecies,
                                    onChanged: (value) {
                                      setState(() {
                                        _selectedSpecies = value;
                                        _showCustomSpeciesField = value == 'Other';
                                        if (value != 'Other') {
                                          customSpeciesController.clear();
                                          _customSpeciesError = '';
                                          _customSpeciesSuccess = '';
                                          _validatedCustomSpecies = '';
                                          _isValidatingWithAI = false;
                                          _debounce?.cancel();
                                          c.updateSpecies(value ?? '');
                                        }
                                      });
                                    },
                                    decoration: const InputDecoration(
                                      hintText: 'Select species',
                                      border: OutlineInputBorder(),
                                    ),
                                    items: (_speciesList ?? []).map((species) {
                                      return DropdownMenuItem<String>(
                                        value: species,
                                        child: Text(species),
                                      );
                                    }).toList(),
                                    validator: (v) {
                                      if (v == null || v.isEmpty) {
                                        return 'Species is required';
                                      }
                                      if (v == 'Other' && _validatedCustomSpecies.isEmpty) {
                                        return 'Please enter and validate a custom species';
                                      }
                                      return null;
                                    },
                                  ),

                                  // Custom species field (appears below dropdown)
                                  if (_showCustomSpeciesField) ...[
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: customSpeciesController,
                                      textInputAction: TextInputAction.next,
                                      enabled: !_isValidatingWithAI,
                                      decoration: InputDecoration(
                                        hintText: 'e.g., Parrot, Turtle, Hedgehog, Koala',
                                        hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),

                                        // Softer border colors
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(14),
                                          borderSide: BorderSide(
                                            color: _customSpeciesError.isNotEmpty && _customSpeciesError != 'already_in_list'
                                                ? Colors.orange.shade300  // Softer orange instead of red
                                                : _validatedCustomSpecies.isNotEmpty
                                                ? Colors.green.shade400
                                                : _customSpeciesError == 'already_in_list'
                                                ? Colors.blue.shade300  // Blue for "already in list"
                                                : Colors.black26,
                                            width: (_customSpeciesError.isNotEmpty || _validatedCustomSpecies.isNotEmpty) ? 2 : 1,
                                          ),
                                        ),

                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(14),
                                          borderSide: BorderSide(
                                            color: _customSpeciesError.isNotEmpty && _customSpeciesError != 'already_in_list'
                                                ? Colors.orange.shade300
                                                : _validatedCustomSpecies.isNotEmpty
                                                ? Colors.green.shade400
                                                : _customSpeciesError == 'already_in_list'
                                                ? Colors.blue.shade300
                                                : Colors.black26,
                                            width: (_customSpeciesError.isNotEmpty || _validatedCustomSpecies.isNotEmpty) ? 2 : 1,
                                          ),
                                        ),

                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(14),
                                          borderSide: BorderSide(
                                            color: _customSpeciesError.isNotEmpty && _customSpeciesError != 'already_in_list'
                                                ? Colors.orange.shade400
                                                : _validatedCustomSpecies.isNotEmpty
                                                ? Colors.green.shade500
                                                : _customSpeciesError == 'already_in_list'
                                                ? Colors.blue.shade400
                                                : ThemeColors.primaryBlue,
                                            width: 2,
                                          ),
                                        ),

                                        // Show error text for actual errors (not for "already in list")
                                        errorText: _customSpeciesError.isNotEmpty && _customSpeciesError != 'already_in_list'
                                            ? _getErrorMessage(_customSpeciesError)
                                            : null,
                                        errorStyle: TextStyle(
                                          color: Colors.orange.shade700,  // Softer error color
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),

                                        // Helper text for success messages and "already in list"
                                        helperText: _customSpeciesSuccess.isNotEmpty ? _customSpeciesSuccess : null,
                                        helperMaxLines: 2,
                                        helperStyle: TextStyle(
                                          color: _isValidatingWithAI
                                              ? Colors.blue.shade700
                                              : _customSpeciesError == 'already_in_list'
                                              ? Colors.blue.shade700  // Blue for "already in list"
                                              : _customSpeciesSuccess.contains('Keep typing')
                                              ? Colors.grey.shade600
                                              : Colors.green.shade700,
                                          fontWeight: _isValidatingWithAI || _validatedCustomSpecies.isNotEmpty
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                          fontSize: 12.5,
                                        ),

                                        // Icon based on state
                                        suffixIcon: _isValidatingWithAI
                                            ? Padding(
                                          padding: const EdgeInsets.all(12.0),
                                          child: SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.5,
                                              valueColor: AlwaysStoppedAnimation<Color>(
                                                Colors.blue.shade600,
                                              ),
                                            ),
                                          ),
                                        )
                                            : _validatedCustomSpecies.isNotEmpty
                                            ? Icon(Icons.check_circle, color: Colors.green.shade600, size: 24)
                                            : _customSpeciesError == 'already_in_list'
                                            ? Icon(Icons.info_outline, color: Colors.blue.shade600, size: 24)
                                            : _customSpeciesError.isNotEmpty
                                            ? Icon(Icons.help_outline, color: Colors.orange.shade600, size: 24)
                                            : null,

                                        contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 14,
                                        ),
                                      ),

                                      inputFormatters: [
                                        FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z\s]')),
                                      ],

                                      onChanged: _validateCustomSpeciesRealtime,

                                      validator: (v) {
                                        if (_showCustomSpeciesField) {
                                          if (v == null || v.trim().isEmpty) {
                                            return 'Please enter an animal name';
                                          }
                                          if (_isValidatingWithAI) {
                                            return 'Just a moment... validating';
                                          }
                                          if (_customSpeciesError == 'already_in_list') {
                                            return 'Please select this species from the dropdown above';
                                          }
                                          if (_validatedCustomSpecies.isEmpty) {
                                            return _getErrorMessage(_customSpeciesError);
                                          }
                                        }
                                        return null;
                                      },
                                    ),
                                  ],
                                ],
                              ),
                            ),

                            // Breed
                            _Field(
                              label: 'Breed',
                              error: c.errors['breed'],
                              child: TextFormField(
                                initialValue: c.breed,
                                onChanged: c.updateBreed,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(hintText: ''),
                                validator: PetValidators.validateBreed,
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\s-]')),
                                ],
                              ),
                            ),

                            // Gender
                            _Field(
                              label: 'Gender *',
                              error: c.errors['gender'],
                              child: DropdownButtonFormField<String>(
                                initialValue: (c.gender != null && c.gender!.isNotEmpty)
                                    ? c.gender
                                    : null,
                                onChanged: (value) => c.updateGender(value ?? ''),
                                decoration: const InputDecoration(
                                  hintText: 'Select gender',
                                  border: OutlineInputBorder(),
                                ),
                                items: const ['Male', 'Female', 'Unknown'].map((gender) {
                                  return DropdownMenuItem<String>(
                                    value: gender,
                                    child: Text(gender),
                                  );
                                }).toList(),
                                validator: (v) {
                                  if (v == null || v.isEmpty) {
                                    return 'Gender is required';
                                  }
                                  return null;
                                },
                              ),
                            ),

                            // Age + Weight
                            Row(
                              children: [
                                Expanded(
                                  child: _Field(
                                    label: 'Age (months) *',
                                    error: c.errors['age'],
                                    child: TextFormField(
                                      controller: ageController,
                                      onChanged: c.updateAgeMonths,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      inputFormatters: [
                                        FilteringTextInputFormatter.allow(
                                          RegExp(r'^\d*\.?\d*$'),
                                        ),
                                      ],
                                      decoration: const InputDecoration(hintText: 'e.g., 0.5, 3, 12.75'),
                                      validator: PetValidators.validateAgeMonths,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _Field(
                                    label: 'Weight (kg)',
                                    child: TextFormField(
                                      controller: weightController,
                                      onChanged: c.updateWeight,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      decoration: const InputDecoration(hintText: 'e.g., 4.5'),
                                      validator: PetValidators.validateWeight,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            // Medical Info
                            _Field(
                              label: 'Medical Information',
                              error: c.errors['medicalInfo'],
                              child: TextFormField(
                                initialValue: c.medicalInfo,
                                onChanged: c.updateMedicalInfo,
                                maxLines: 2,
                                maxLength: 500,
                                decoration: const InputDecoration(hintText: ''),
                                validator: PetValidators.validateMedicalInfo,
                              ),
                            ),

                            // Photo Picker
                            _Field(
                              label: 'Pet Photo',
                              child: SizedBox(
                                height: 80,
                                child: PhotoPickerWidget(
                                  imageUrl: c.imageUrl,
                                  onImageUrlChanged: c.updateImageUrl,
                                  borderColor: Colors.black26,
                                ),
                              ),
                            ),

                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                const Text(
                                  'Add',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: ThemeColors.babyBlue,
                                    shape: const CircleBorder(),
                                    padding: const EdgeInsets.all(12),
                                    elevation: 0,
                                  ),
                                  onPressed: !c.isSaving && !_isValidatingWithAI
                                      ? () => savePet(context, c)
                                      : null,
                                  child: c.isSaving
                                      ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                      : const Icon(Icons.arrow_right_alt, size: 28, color: Colors.white),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final String? error;
  final Widget child;

  const _Field({
    required this.label,
    this.error,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          child,
          if (error != null) ...[
            const SizedBox(height: 6),
            Text(
              error!,
              style: const TextStyle(color: ThemeColors.error),
            ),
          ]
        ],
      ),
    );
  }
}