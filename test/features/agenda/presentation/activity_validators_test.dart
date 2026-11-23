import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/features/agenda/domain/activity.dart';
import 'package:piso_en_comun/features/agenda/presentation/activity_validators.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  final start = DateTime(2026, 9, 1);
  final end = DateTime(2027, 6, 30);

  test('the title is required and at most 100 characters', () {
    expect(validateActivityTitle(' '), 'Introduce un título.');
    expect(
      validateActivityTitle('a' * 101),
      'El título no puede superar los 100 caracteres.',
    );
    expect(validateActivityTitle('Visita del fontanero'), isNull);
  });

  test('the date is required and must be inside the flat period', () {
    expect(validateActivityDate(null, start, end), 'Elige el día.');
    expect(
      validateActivityDate(DateTime(2027, 7, 1), start, end),
      'El día debe estar entre el 1 sept 2026 y el 30 jun 2027.',
    );
    expect(validateActivityDate(DateTime(2026, 9, 1), start, end), isNull);
    expect(validateActivityDate(DateTime(2027, 6, 30), start, end), isNull);
  });

  test('the start time is required and the end time must come after it', () {
    expect(validateStartTime(null), 'Elige la hora de inicio.');
    expect(
      validateEndTime(const LocalTime(18, 0), const LocalTime(17, 0)),
      'La hora de fin debe ser posterior a la de inicio.',
    );
    expect(
      validateEndTime(const LocalTime(18, 0), const LocalTime(18, 0)),
      'La hora de fin debe ser posterior a la de inicio.',
    );
    expect(validateEndTime(const LocalTime(18, 0), null), isNull);
    expect(
      validateEndTime(const LocalTime(17, 0), const LocalTime(18, 0)),
      isNull,
    );
  });

  test('area and notes are optional with a maximum length', () {
    expect(validateActivityArea(''), isNull);
    expect(
      validateActivityArea('a' * 61),
      'La zona no puede superar los 60 caracteres.',
    );
    expect(
      validateActivityNotes('a' * 501),
      'Las notas no pueden superar los 500 caracteres.',
    );
  });
}
