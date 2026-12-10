import 'package:intl/intl.dart';

import '../../l10n/l10n.dart';

/// Dates without time (flat periods, agenda days) travel as `YYYY-MM-DD`
/// and are handled as local calendar dates, so no time zone can move them
/// to the previous or next day.
DateTime parseDbDate(String value) {
  final parts = value.split('-').map(int.parse).toList();
  return DateTime(parts[0], parts[1], parts[2]);
}

String toDbDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Whether the user chose English. Only the exact locale the language
/// picker sets counts: intl fills an unset default locale with the system
/// one ("en_US") the first time something formats without a locale, and
/// that must not switch the app's dates to English.
bool get isEnglishFormat => formatLocale == 'en';

/// Formats in the app's language, read on every call so a language change
/// applies at once. English puts the month before the day.
String _format(DateTime date, {required String es, required String en}) {
  final english = isEnglishFormat;
  return DateFormat(english ? en : es, english ? 'en' : 'es_ES').format(date);
}

/// "1 sept 2026" ("Sep 1, 2026" in English)
String formatDate(DateTime date) =>
    _format(date, es: 'd MMM y', en: 'MMM d, y');

/// "martes, 6 oct 2026" ("Tuesday, Oct 6, 2026" in English)
String formatLongDate(DateTime date) =>
    _format(date, es: 'EEEE, d MMM y', en: 'EEEE, MMM d, y');

/// "1 sept 2026 – 30 jun 2027"
String formatDateRange(DateTime start, DateTime end) =>
    '${formatDate(start)} – ${formatDate(end)}';

/// Range and starting day for a date picker. The picker asserts that the
/// initial date lies inside the range, so the value is clamped into it, and
/// an old saved value widens the default range instead of being cut off.
({DateTime first, DateTime initial, DateTime last}) datePickerBounds({
  DateTime? value,
  DateTime? firstDate,
  DateTime? lastDate,
  required DateTime now,
}) {
  var first = firstDate ?? DateTime(now.year - 5);
  var last = lastDate ?? DateTime(now.year + 10, 12, 31);
  if (value != null && firstDate == null && value.isBefore(first)) {
    first = value;
  }
  if (value != null && lastDate == null && value.isAfter(last)) {
    last = value;
  }
  if (last.isBefore(first)) last = first;

  var initial = value ?? now;
  if (initial.isBefore(first)) initial = first;
  if (initial.isAfter(last)) initial = last;
  return (first: first, initial: initial, last: last);
}
