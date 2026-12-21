/// The same form rules as the website (ui/auth-form.js). Each one returns an
/// error message, or null when the value is fine.
library;

final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
final _letter = RegExp(r'[A-Za-z]');
final _number = RegExp(r'[0-9]');

String? checkFullName(String value) =>
    value.trim().length < 2 ? 'Please enter your full name.' : null;

String? checkEmail(String value) => _email.hasMatch(value.trim())
    ? null
    : 'Please enter a valid email address.';

/// For a new password. Login only checks that there is one.
String? checkPassword(String value) {
  if (value.length < 8) return 'Password must be at least 8 characters.';
  if (!_letter.hasMatch(value) || !_number.hasMatch(value)) {
    return 'Password must contain at least one letter and one number.';
  }
  return null;
}
