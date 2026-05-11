class Validators {
  Validators._();

  /// Characters commonly used in script/SQL injection attempts
  static final RegExp _dangerousChars = RegExp(
    r'''[<>"'`;\\]''',
  );

  /// Trims and collapses multiple spaces into one
  static String sanitize(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Returns true if value contains dangerous characters
  static bool hasDangerousChars(String value) {
    return _dangerousChars.hasMatch(value);
  }

  static String? required(
    String? value, [
    String fieldName = 'This field',
  ]) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }

    if (hasDangerousChars(value)) {
      return '$fieldName contains invalid characters';
    }

    return null;
  }

  static String? optionalText(
    String? value, {
    int maxLength = 500,
    String fieldName = 'Field',
  }) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }

    final sanitized = sanitize(value);

    if (hasDangerousChars(sanitized)) {
      return '$fieldName contains invalid characters';
    }

    if (sanitized.length > maxLength) {
      return '$fieldName must be $maxLength characters or less';
    }

    return null;
  }

  static String? roomNumber(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Room number is required';
    }

    final sanitized = sanitize(value);

    if (hasDangerousChars(sanitized)) {
      return 'Room number contains invalid characters';
    }

    if (sanitized.length > 20) {
      return 'Room number is too long (max 20 chars)';
    }

    final re = RegExp(r'^[A-Za-z0-9\-_\/ ]+$');

    if (!re.hasMatch(sanitized)) {
      return 'Room number may only contain letters, numbers, spaces, - _ /';
    }

    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }

    final sanitized = value.trim();

    final re = RegExp(
      r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
    );

    if (!re.hasMatch(sanitized)) {
      return 'Enter a valid email address';
    }

    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }

    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }

    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // optional
    }

    final sanitized = value.replaceAll(' ', '');

    final re = RegExp(r'^(\+63|0)\d{10}$');

    if (!re.hasMatch(sanitized)) {
      return 'Enter a valid PH phone number (e.g. 09171234567)';
    }

    return null;
  }

  static String? positiveNumber(
    String? value, [
    String fieldName = 'Value',
  ]) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }

    final sanitized = value.trim();

    final number = double.tryParse(sanitized);

    if (number == null) {
      return '$fieldName must be a number';
    }

    if (number < 0) {
      return '$fieldName must be 0 or greater';
    }

    return null;
  }

  static String? meterReading({
    required String? value,
    required double previousReading,
    String fieldName = 'Current reading',
  }) {
    final baseValidation = positiveNumber(value, fieldName);

    if (baseValidation != null) {
      return baseValidation;
    }

    final current = double.parse(value!.trim());

    if (current < previousReading) {
      return '$fieldName must be greater than or equal to '
          'previous reading ($previousReading)';
    }

    return null;
  }

  static String? confirmPassword(
    String? value,
    String original,
  ) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }

    if (value != original) {
      return 'Passwords do not match';
    }

    return null;
  }
}