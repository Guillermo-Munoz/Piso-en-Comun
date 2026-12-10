import 'package:flutter/material.dart';

import '../../../core/formatting/dates.dart';
import '../../../l10n/l10n.dart';
import '../domain/activity.dart';

/// Chip label.
String categoryShortLabel(ActivityCategory category, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (category) {
    ActivityCategory.cleaning => t.agendaCategoryCleaning,
    ActivityCategory.shopping => t.agendaCategoryShopping,
    ActivityCategory.technician => t.agendaCategoryTechnician,
    ActivityCategory.meeting => t.agendaCategoryMeetings,
  };
}

/// Full name, as in the brief.
String categoryLabel(ActivityCategory category, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (category) {
    ActivityCategory.cleaning => t.agendaCategoryCleaningLong,
    ActivityCategory.shopping => t.agendaCategoryShoppingLong,
    ActivityCategory.technician => t.agendaCategoryTechnicianLong,
    ActivityCategory.meeting => t.agendaCategoryMeetings,
  };
}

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

/// "Hoy", "Mañana" or the long date ("Today", "Tomorrow" in English).
String relativeDayLabel(DateTime date, DateTime now, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  // UTC midnights, so a daylight-saving change never shortens a day.
  final today = DateTime.utc(now.year, now.month, now.day);
  final day = DateTime.utc(date.year, date.month, date.day);
  return switch (day.difference(today).inDays) {
    0 => t.agendaToday,
    1 => t.agendaTomorrow,
    _ => formatLongDate(date),
  };
}
