/// Form validators. Each returns the message shown under the field, or null
/// when the value is valid.
library;

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final _recoveryCodePattern = RegExp(r'^\d{6,10}$');

const minPasswordLength = 8;
const maxDisplayNameLength = 50;

String? validateEmail(String? value) {
  final email = (value ?? '').trim();
  if (email.isEmpty) return 'Introduce tu correo.';
  if (!_emailPattern.hasMatch(email)) return 'Introduce un correo válido.';
  return null;
}

String? validatePasswordPresent(String? value) =>
    (value ?? '').isEmpty ? 'Introduce tu contraseña.' : null;

String? validateNewPassword(String? value) {
  final password = value ?? '';
  if (password.isEmpty) return 'Introduce una contraseña.';
  if (password.length < minPasswordLength) {
    return 'La contraseña debe tener al menos $minPasswordLength caracteres.';
  }
  return null;
}

String? validatePasswordConfirmation(String? password, String? confirmation) =>
    password == confirmation ? null : 'Las contraseñas no coinciden.';

String? validateDisplayName(String? value) {
  final name = (value ?? '').trim();
  if (name.isEmpty) return 'Introduce tu nombre.';
  if (name.length > maxDisplayNameLength) {
    return 'El nombre no puede superar los $maxDisplayNameLength caracteres.';
  }
  return null;
}

String? validateRecoveryCode(String? value) {
  final code = (value ?? '').trim();
  if (code.isEmpty) return 'Introduce el código del correo.';
  if (!_recoveryCodePattern.hasMatch(code)) {
    return 'Revisa el código: son entre 6 y 10 números.';
  }
  return null;
}
