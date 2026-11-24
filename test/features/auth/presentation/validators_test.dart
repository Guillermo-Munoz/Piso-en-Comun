import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/auth/presentation/validators.dart';

void main() {
  test('email is required and must look like an address', () {
    expect(validateEmail(''), 'Introduce tu correo.');
    expect(validateEmail('paula'), 'Introduce un correo válido.');
    expect(validateEmail('paula@test'), 'Introduce un correo válido.');
    expect(validateEmail(' paula@test.local '), isNull);
  });

  test('password is required to sign in', () {
    expect(validatePasswordPresent(''), 'Introduce tu contraseña.');
    expect(validatePasswordPresent('x'), isNull);
  });

  test('a new password needs at least 8 characters', () {
    expect(validateNewPassword(''), 'Introduce una contraseña.');
    expect(
      validateNewPassword('1234567'),
      'La contraseña debe tener al menos 8 caracteres.',
    );
    expect(validateNewPassword('12345678'), isNull);
  });

  test('the confirmation must match the password', () {
    expect(
      validatePasswordConfirmation('abcdefgh', 'abcdefgx'),
      'Las contraseñas no coinciden.',
    );
    expect(validatePasswordConfirmation('abcdefgh', 'abcdefgh'), isNull);
  });

  test('the display name is required and at most 50 characters', () {
    expect(validateDisplayName('   '), 'Introduce tu nombre.');
    expect(
      validateDisplayName('a' * 51),
      'El nombre no puede superar los 50 caracteres.',
    );
    expect(validateDisplayName('Paula'), isNull);
  });

  test('the recovery code is the 6 to 10 digit number from the email', () {
    expect(validateRecoveryCode(''), 'Introduce el código del correo.');
    expect(
      validateRecoveryCode('12a456'),
      'Revisa el código: son entre 6 y 10 números.',
    );
    expect(
      validateRecoveryCode('12345'),
      'Revisa el código: son entre 6 y 10 números.',
    );
    expect(validateRecoveryCode(' 123456 '), isNull);
  });
}
