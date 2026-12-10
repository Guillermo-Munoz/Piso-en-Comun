import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

extension AppLocalizationsContext on BuildContext {
  /// The texts in the app's language. Widgets built without the app's
  /// localizations (most widget tests) get the Spanish ones, the app's
  /// default language.
  AppLocalizations get l10n =>
      AppLocalizations.of(this) ?? lookupAppLocalizations(const Locale('es'));
}

/// The locale dates and amounts are formatted in: the app's language, or
/// Spanish (Spain) until one is chosen.
String get formatLocale => Intl.defaultLocale ?? 'es_ES';
