import '../../../core/formatting/dates.dart';
import '../domain/activity.dart';

const maxActivityTitleLength = 100;
const maxActivityAreaLength = 60;
const maxActivityNotesLength = 500;

String? validateActivityTitle(String? value) {
  final title = (value ?? '').trim();
  if (title.isEmpty) return 'Introduce un título.';
  if (title.length > maxActivityTitleLength) {
    return 'El título no puede superar los $maxActivityTitleLength caracteres.';
  }
  return null;
}

String? validateActivityDate(
  DateTime? date,
  DateTime periodStart,
  DateTime periodEnd,
) {
  if (date == null) return 'Elige el día.';
  if (date.isBefore(periodStart) || date.isAfter(periodEnd)) {
    return 'El día debe estar entre el ${formatDate(periodStart)} y el '
        '${formatDate(periodEnd)}.';
  }
  return null;
}

String? validateStartTime(LocalTime? start) =>
    start == null ? 'Elige la hora de inicio.' : null;

String? validateEndTime(LocalTime? start, LocalTime? end) {
  if (start == null || end == null) return null;
  if (!start.isBefore(end)) {
    return 'La hora de fin debe ser posterior a la de inicio.';
  }
  return null;
}

String? validateActivityArea(String? value) =>
    (value ?? '').trim().length > maxActivityAreaLength
    ? 'La zona no puede superar los $maxActivityAreaLength caracteres.'
    : null;

String? validateActivityNotes(String? value) =>
    (value ?? '').trim().length > maxActivityNotesLength
    ? 'Las notas no pueden superar los $maxActivityNotesLength caracteres.'
    : null;
