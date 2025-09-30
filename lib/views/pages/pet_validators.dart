import 'package:flutter/material.dart';

class PetValidators {
  static String? validateName(String? v) {
    if (v == null || v.trim().isEmpty) return 'Pet name is required';
    if (v.trim().length < 2) return 'Min 2 characters';
    if (v.trim().length > 50) return 'Max 50 characters';
    return null;
  }

  /// Breed: يسمح فقط بحروف (عربي/إنجليزي) + مسافات + شرطة، ويمنع الأرقام
  /// عدّلي السطر الأول لو تبينه إلزامي.
  static String? validateBreed(String? v) {
    final text = v?.trim() ?? '';
    if (text.isEmpty) return null; // اجعليها: 'Breed is required' لو تبينه إجباري
    if (text.length > 50) return 'Max 50 characters';

    final regex = RegExp(r'^[A-Za-z\u0600-\u06FF\s\-]+$');
    if (!regex.hasMatch(text)) {
      return 'Only letters, spaces, and hyphens allowed';
    }
    return null;
  }

  /// Age months: يمنع 0 ويقبل كسور مثل 0.5
  static String? validateAgeMonths(String? v) {
    if (v == null || v.trim().isEmpty) return 'Age is required';
    final d = double.tryParse(v.trim());
    if (d == null) return 'Enter a valid number';
    if (d <= 0) return 'Must be greater than 0'; // يمنع 0
    if (d > 360) return 'Max 360 months (30 years)';

    // (اختياري) منزلة عشرية واحدة
    final parts = v.trim().split('.');
    if (parts.length > 1 && parts[1].length > 1) return 'One decimal only';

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
