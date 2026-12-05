import 'package:flutter/services.dart';

class AtlasValidators {
  AtlasValidators._();

  static final List<TextInputFormatter> phoneInputFormatters = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(11),
  ];

  static String normalizeEmail(String email) => email.trim().toLowerCase();

  static String? requiredField(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  static String? fullName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Full name is required';
    }
    if (RegExp(r'\d').hasMatch(trimmed)) {
      return 'Full name must not contain numbers';
    }
    if (!RegExp(r"^[\p{L}\s'.’\-]+$", unicode: true).hasMatch(trimmed)) {
      return 'Full name contains invalid characters';
    }
    return null;
  }

  static String? phone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Phone number is required';
    }
    if (RegExp(r'[^0-9]').hasMatch(trimmed)) {
      return 'Phone number must contain only numbers';
    }
    if (trimmed.length != 11) {
      return 'Phone number must be exactly 11 digits';
    }
    return null;
  }

  static String? email(String? value) {
    final trimmed = normalizeEmail(value ?? '');
    if (trimmed.isEmpty) {
      return 'Email address is required';
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  static String? password(String? value, {int minLength = 8}) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Password is required';
    }
    if (raw.length < minLength) {
      return 'Password must be at least $minLength characters';
    }
    return null;
  }

  static String? confirmPassword(String? value, String originalPassword) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Please confirm your password';
    }
    if (raw != originalPassword) {
      return 'Passwords do not match';
    }
    return null;
  }
}

