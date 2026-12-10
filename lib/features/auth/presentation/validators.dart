/// Form validators. Each returns the message shown under the field, in the
/// app's language, or null when the value is valid.
library;

import '../../../l10n/l10n.dart';

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final _recoveryCodePattern = RegExp(r'^\d{6,10}$');

const minPasswordLength = 8;
const maxDisplayNameLength = 50;

String? validateEmail(String? value) {
  final email = (value ?? '').trim();
  if (email.isEmpty) return currentL10n.authEmailRequired;
  if (!_emailPattern.hasMatch(email)) return currentL10n.authEmailInvalid;
  return null;
}

String? validatePasswordPresent(String? value) =>
    (value ?? '').isEmpty ? currentL10n.authPasswordRequired : null;

String? validateNewPassword(String? value) {
  final password = value ?? '';
  if (password.isEmpty) return currentL10n.authNewPasswordRequired;
  if (password.length < minPasswordLength) {
    return currentL10n.authPasswordTooShort(minPasswordLength);
  }
  return null;
}

String? validatePasswordConfirmation(String? password, String? confirmation) =>
    password == confirmation ? null : currentL10n.authPasswordsMismatch;

String? validateDisplayName(String? value) {
  final name = (value ?? '').trim();
  if (name.isEmpty) return currentL10n.authNameRequired;
  if (name.length > maxDisplayNameLength) {
    return currentL10n.authNameTooLong(maxDisplayNameLength);
  }
  return null;
}

String? validateRecoveryCode(String? value) {
  final code = (value ?? '').trim();
  if (code.isEmpty) return currentL10n.authCodeRequired;
  if (!_recoveryCodePattern.hasMatch(code)) return currentL10n.authCodeInvalid;
  return null;
}
