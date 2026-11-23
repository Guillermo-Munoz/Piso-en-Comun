import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/flats/presentation/flat_validators.dart';

void main() {
  test('the name is required and at most 80 characters', () {
    expect(validateFlatTitle('  '), 'Introduce el nombre del piso o periodo.');
    expect(
      validateFlatTitle('a' * 81),
      'El nombre no puede superar los 80 caracteres.',
    );
    expect(validateFlatTitle('Piso Lavapiés'), isNull);
  });

  test('the address is required and at most 160 characters', () {
    expect(validateFlatAddress(''), 'Introduce la dirección.');
    expect(
      validateFlatAddress('a' * 161),
      'La dirección no puede superar los 160 caracteres.',
    );
    expect(validateFlatAddress('Calle Mayor 1'), isNull);
  });

  test('both dates are required and the end cannot precede the start', () {
    expect(validateStartDate(null), 'Elige la fecha de inicio.');
    expect(validateStartDate(DateTime(2026, 9, 1)), isNull);
    expect(
      validateEndDate(DateTime(2026, 9, 1), null),
      'Elige la fecha de fin.',
    );
    expect(
      validateEndDate(DateTime(2026, 9, 1), DateTime(2026, 8, 31)),
      'La fecha de fin no puede ser anterior a la de inicio.',
    );
    expect(validateEndDate(DateTime(2026, 9, 1), DateTime(2026, 9, 1)), isNull);
    expect(validateEndDate(null, DateTime(2026, 9, 1)), isNull);
  });

  test('the description is optional and at most 500 characters', () {
    expect(validateFlatDescription(''), isNull);
    expect(
      validateFlatDescription('a' * 501),
      'La descripción no puede superar los 500 caracteres.',
    );
  });
}
