/// Money helpers. Amounts are always integer euro cents: floating point
/// cannot represent values like 0,10 exactly and balances must match to the
/// cent.
library;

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

/// Formats cents in Spanish style: "1.234,56 €".
///
/// With [signed], positive amounts get "+" and negative ones the
/// typographic minus "−", matching the balance table in the brief.
String formatCents(int cents, {bool signed = false}) {
  final absolute = cents.abs();
  final euros = _groupThousands((absolute ~/ 100).toString());
  final decimals = (absolute % 100).toString().padLeft(2, '0');

  final sign = switch (cents) {
    < 0 => signed ? _minus : '-',
    > 0 when signed => '+',
    _ => '',
  };
  return '$sign$euros,$decimals$_nbsp€';
}

/// Text for an editable amount field: "1234,56", without thousands
/// separators, so [tryParseEurosToCents] reads it back unchanged.
String formatCentsForInput(int cents) {
  final absolute = cents.abs();
  final decimals = (absolute % 100).toString().padLeft(2, '0');
  return '${cents < 0 ? '-' : ''}${absolute ~/ 100},$decimals';
}

String _groupThousands(String digits) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}
