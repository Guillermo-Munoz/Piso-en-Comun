import '../../../core/formatting/dates.dart';
import '../../../l10n/l10n.dart';
import '../domain/activity.dart';

const maxActivityTitleLength = 100;
const maxActivityAreaLength = 60;
const maxActivityNotesLength = 500;

String? validateActivityTitle(String? value) {
  final title = (value ?? '').trim();
  if (title.isEmpty) return currentL10n.agendaTitleRequired;
  if (title.length > maxActivityTitleLength) {
    return currentL10n.agendaTitleTooLong(maxActivityTitleLength);
  }
  return null;
}

String? validateActivityDate(
  DateTime? date,
  DateTime periodStart,
  DateTime periodEnd,
) {
  if (date == null) return currentL10n.agendaDayRequired;
  if (date.isBefore(periodStart) || date.isAfter(periodEnd)) {
    return currentL10n.agendaDayOutsidePeriod(
      formatDate(periodStart),
      formatDate(periodEnd),
    );
  }
  return null;
}

String? validateStartTime(LocalTime? start) =>
    start == null ? currentL10n.agendaStartRequired : null;

String? validateEndTime(LocalTime? start, LocalTime? end) {
  if (start == null || end == null) return null;
  if (!start.isBefore(end)) return currentL10n.agendaEndBeforeStart;
  return null;
}

String? validateActivityArea(String? value) =>
    (value ?? '').trim().length > maxActivityAreaLength
    ? currentL10n.agendaAreaTooLong(maxActivityAreaLength)
    : null;

String? validateActivityNotes(String? value) =>
    (value ?? '').trim().length > maxActivityNotesLength
    ? currentL10n.agendaNotesTooLong(maxActivityNotesLength)
    : null;
