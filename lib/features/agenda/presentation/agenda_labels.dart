import 'package:flutter/material.dart';

import '../../../core/formatting/dates.dart';
import '../domain/activity.dart';

/// Chip label.
String categoryShortLabel(ActivityCategory category) => switch (category) {
  ActivityCategory.cleaning => 'Limpieza',
  ActivityCategory.shopping => 'Compras',
  ActivityCategory.technician => 'Técnico',
  ActivityCategory.meeting => 'Reuniones',
};

/// Full name, as in the brief.
String categoryLabel(ActivityCategory category) => switch (category) {
  ActivityCategory.cleaning => 'Turnos de limpieza',
  ActivityCategory.shopping => 'Compras comunes',
  ActivityCategory.technician => 'Visitas del técnico',
  ActivityCategory.meeting => 'Reuniones',
};

IconData categoryIcon(ActivityCategory category) => switch (category) {
  ActivityCategory.cleaning => Icons.cleaning_services_outlined,
  ActivityCategory.shopping => Icons.shopping_cart_outlined,
  ActivityCategory.technician => Icons.handyman_outlined,
  ActivityCategory.meeting => Icons.groups_outlined,
};

/// "17:00 – 18:00" or "17:00".
String timeRangeLabel(Activity activity) => switch (activity.endTime) {
  final end? => '${activity.startTime.format()} – ${end.format()}',
  null => activity.startTime.format(),
};

/// "Hoy", "Mañana" or the long date.
String relativeDayLabel(DateTime date, DateTime now) {
  // UTC midnights, so a daylight-saving change never shortens a day.
  final today = DateTime.utc(now.year, now.month, now.day);
  final day = DateTime.utc(date.year, date.month, date.day);
  return switch (day.difference(today).inDays) {
    0 => 'Hoy',
    1 => 'Mañana',
    _ => formatLongDate(date),
  };
}
