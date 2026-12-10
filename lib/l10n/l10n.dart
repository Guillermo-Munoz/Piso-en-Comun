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

/// Whether the user picked English. Only the exact locale the language
/// picker sets counts: intl fills in the system locale (often `en_US`) as
/// soon as anything formats without one, and that must not switch the app.
bool get isEnglishChosen => Intl.defaultLocale == 'en';

/// The locale dates and amounts are formatted in: the app's language, or
/// Spanish (Spain) until one is chosen.
String get formatLocale => isEnglishChosen ? 'en' : 'es_ES';

/// The texts in the app's language, for code that runs without a
/// [BuildContext]: validators, error messages and labels built outside a
/// widget. Spanish until a language is chosen.
AppLocalizations get currentL10n =>
    lookupAppLocalizations(Locale(isEnglishChosen ? 'en' : 'es'));
