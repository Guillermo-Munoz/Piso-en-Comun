/// Money helpers. Amounts are always integer euro cents: floating point
/// cannot represent values like 0,10 exactly and balances must match to the
/// cent.
library;

import '../formatting/dates.dart';

final _amountPattern = RegExp(r'^(\d+)(?:[.,](\d{1,2}))?$');

/// Parses what a user types ("12,34", "12.34", "90", "24 €") into cents.
///
/// Returns null for empty, negative or malformed input, or more than two
/// decimals. Thousands separators are not accepted, so "1,234" is rejected
/// instead of being silently read as 1,23 €.
int? tryParseEurosToCents(String input) {
  final normalized = input.replaceAll('€', '').trim();
  final match = _amountPattern.firstMatch(normalized);
  if (match == null) return null;

  final euros = int.parse(match.group(1)!);
  final decimals = (match.group(2) ?? '').padRight(2, '0');
  return euros * 100 + int.parse(decimals);
}

const _nbsp = ' ';
const _minus = '−';

/// Whether amounts follow English style; otherwise Spanish style.
bool get _english => isEnglishFormat;

/// Formats cents in the app's language: "1.234,56 €" in Spanish,
/// "€1,234.56" in English.
///
/// With [signed], positive amounts get "+" and negative ones the
/// typographic minus "−", matching the balance table in the brief.
String formatCents(int cents, {bool signed = false}) {
  final english = _english;
  final absolute = cents.abs();
  final euros = _groupThousands(
    (absolute ~/ 100).toString(),
    english ? ',' : '.',
  );
  final decimals = (absolute % 100).toString().padLeft(2, '0');

  final sign = switch (cents) {
    < 0 => signed ? _minus : '-',
    > 0 when signed => '+',
    _ => '',
  };
  return english ? '$sign€$euros.$decimals' : '$sign$euros,$decimals$_nbsp€';
}

/// Text for an editable amount field: "1234,56" ("1234.56" in English),
/// without thousands separators, so [tryParseEurosToCents] reads it back
/// unchanged.
String formatCentsForInput(int cents) {
  final absolute = cents.abs();
  final decimals = (absolute % 100).toString().padLeft(2, '0');
  final separator = _english ? '.' : ',';
  return '${cents < 0 ? '-' : ''}${absolute ~/ 100}$separator$decimals';
}

String _groupThousands(String digits, String separator) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(separator);
    buffer.write(digits[i]);
  }
  return buffer.toString();
}
