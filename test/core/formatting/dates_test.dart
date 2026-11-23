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
    expect(formatDate(DateTime(2026, 9, 1)), '1 sept 2026');
    expect(
      formatDateRange(DateTime(2026, 9, 1), DateTime(2027, 6, 30)),
      '1 sept 2026 – 30 jun 2027',
    );
  });
}
