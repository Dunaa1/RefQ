class PetValidators {
  static String? validateName(String? v) {
    if (v == null || v.trim().isEmpty) return 'Pet name is required';
    if (v.trim().length < 2) return 'Min 2 characters';
    if (v.trim().length > 50) return 'Max 50 characters';
    return null;
  }

  static String? validateBreed(String? v) {
    final text = v?.trim() ?? '';
    if (text.isEmpty) return null;
    if (text.length > 50) return 'Max 50 characters';
    final regex = RegExp(r'^[A-Za-z\u0600-\u06FF\s\-]+$');
    if (!regex.hasMatch(text)) {
      return 'Only letters, spaces, and hyphens allowed';
    }

    return null;
  }

  static String? validateAgeMonths(String? v) {
    if (v == null || v.trim().isEmpty) return 'Age is required';
    final i = double.tryParse(v.trim());
    if (i == null) return 'Enter a valid number';
    if (i <= 0) return 'Cannot be negative';
    if (i > 360) return 'Max 360 months (30 years)';
    return null;
  }

  static String? validateWeight(String? v) {
    if (v == null || v.trim().isEmpty) return 'Weight is required';
    final d = double.tryParse(v.trim());
    if (d == null) return 'Enter a valid number';
    if (d <= 0) return 'Must be > 0';
    if (d > 200) return 'Max 200 kg';
    final parts = v.split('.');
    if (parts.length > 1 && parts[1].length > 1) return 'One decimal only';
    return null;
  }

  static String? validateMedicalInfo(String? v) {
    if (v != null && v.trim().length > 500) return 'Max 500 characters';
    return null;
  }
}