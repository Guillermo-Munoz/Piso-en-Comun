import 'package:intl/intl.dart';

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

final _dateFormat = DateFormat('d MMM y', 'es_ES');

/// "1 sept 2026"
String formatDate(DateTime date) => _dateFormat.format(date);

final _longDateFormat = DateFormat('EEEE, d MMM y', 'es_ES');

/// "martes, 6 oct 2026"
String formatLongDate(DateTime date) => _longDateFormat.format(date);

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
