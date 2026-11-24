import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/core/money/money.dart';

void main() {
  group('tryParseEurosToCents', () {
    test('parses Spanish decimal comma without floating point', () {
      expect(tryParseEurosToCents('12,34'), 1234);
      expect(tryParseEurosToCents('0,10'), 10);
      expect(tryParseEurosToCents('19,99'), 1999);
    });

    test('accepts whole euros, one decimal, a dot and surrounding spaces', () {
      expect(tryParseEurosToCents('90'), 9000);
      expect(tryParseEurosToCents('3,5'), 350);
      expect(tryParseEurosToCents('3.50'), 350);
      expect(tryParseEurosToCents('  24 € '), 2400);
    });

    test('rejects empty, negative, malformed or over-precise input', () {
      for (final input in [
        '',
        ' ',
        '-5',
        'abc',
        '1,234',
        '1,2,3',
        ',5',
        '5,',
      ]) {
        expect(tryParseEurosToCents(input), isNull, reason: input);
      }
    });
  });

  group('formatCents', () {
    test('formats in Spanish style with a non-breaking space before €', () {
      expect(formatCents(11400), '114,00 €');
      expect(formatCents(334), '3,34 €');
      expect(formatCents(5), '0,05 €');
      expect(formatCents(123456789), '1.234.567,89 €');
    });

    test(
      'signed format shows + and the typographic minus used by the brief',
      () {
        expect(formatCents(7200, signed: true), '+72,00 €');
        expect(formatCents(-4200, signed: true), '−42,00 €');
        expect(formatCents(0, signed: true), '0,00 €');
      },
    );
  });

  test('input format has no thousands separator and parses back', () {
    for (final cents in [5, 1999, 123456, 123456789]) {
      final text = formatCentsForInput(cents);
      expect(text.contains('.'), isFalse, reason: text);
      expect(tryParseEurosToCents(text), cents, reason: text);
    }
    expect(formatCentsForInput(123456), '1234,56');
  });
}
