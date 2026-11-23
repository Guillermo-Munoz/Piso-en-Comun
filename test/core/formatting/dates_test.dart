import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/core/formatting/dates.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  test('database dates round-trip without time zone drift', () {
    final date = parseDbDate('2026-09-01');
    expect(date, DateTime(2026, 9, 1));
    expect(toDbDate(date), '2026-09-01');
    expect(toDbDate(DateTime(2027, 1, 5, 23, 59)), '2027-01-05');
  });

  test('dates are shown in Spanish', () {
    expect(formatLongDate(DateTime(2026, 10, 6)), 'martes, 6 oct 2026');
    expect(formatDate(DateTime(2026, 9, 1)), '1 sept 2026');
    expect(
      formatDateRange(DateTime(2026, 9, 1), DateTime(2027, 6, 30)),
      '1 sept 2026 – 30 jun 2027',
    );
  });

  group('datePickerBounds', () {
    final now = DateTime(2026, 11, 23);

    test('an end date earlier than a later start opens on the start', () {
      final bounds = datePickerBounds(
        value: DateTime(2026, 9, 1),
        firstDate: DateTime(2026, 10, 1),
        now: now,
      );
      expect(bounds.first, DateTime(2026, 10, 1));
      expect(bounds.initial, DateTime(2026, 10, 1));
    });

    test('an old saved date stays selectable', () {
      final bounds = datePickerBounds(value: DateTime(2018, 2, 1), now: now);
      expect(bounds.first, DateTime(2018, 2, 1));
      expect(bounds.initial, DateTime(2018, 2, 1));
    });

    test('without a value the picker opens today inside the range', () {
      final bounds = datePickerBounds(now: now);
      expect(bounds.first, DateTime(2021));
      expect(bounds.last, DateTime(2036, 12, 31));
      expect(bounds.initial, now);
    });

    test('the initial date never falls after the last date', () {
      final bounds = datePickerBounds(
        value: DateTime(2030, 1, 1),
        lastDate: DateTime(2027, 6, 30),
        now: now,
      );
      expect(bounds.initial, DateTime(2027, 6, 30));
    });
  });
}
