final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final RegExp _regNoPattern = RegExp(r'^[A-Za-z0-9-]{4,20}$');

String? validateName(String? value) {
  final text = value?.trim() ?? '';
  if (text.length < 2) return 'Enter your full name.';
  return null;
}

String? validateRegNo(String? value) {
  final text = value?.trim() ?? '';
  if (!_regNoPattern.hasMatch(text)) {
    return 'Use 4–20 letters, digits, or hyphens.';
  }
  return null;
}

String? validateEmployeeId(String? value) {
  final text = value?.trim() ?? '';
  if (!_regNoPattern.hasMatch(text)) {
    return 'Use 4–20 letters, digits, or hyphens.';
  }
  return null;
}

String? validateEmail(String? value) {
  final text = value?.trim() ?? '';
  if (!_emailPattern.hasMatch(text)) return 'Enter a valid email address.';
  return null;
}

String? validatePassword(String? value) {
  if ((value ?? '').length < 6) return 'Use at least 6 characters.';
  return null;
}

String? validateConfirmPassword(String? value, String original) {
  final passwordError = validatePassword(value);
  if (passwordError != null) return passwordError;
  if (value != original) return 'Passwords do not match.';
  return null;
}
