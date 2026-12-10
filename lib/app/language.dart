import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'appearance.dart';

/// The languages the app is written in.
enum AppLanguage {
  es(Locale('es'), 'es_ES', 'Español'),
  en(Locale('en'), 'en', 'English');

  const AppLanguage(this.locale, this.formatLocale, this.nativeName);

  final Locale locale;

  /// The locale dates and amounts are formatted in.
  final String formatLocale;

  /// The language's own name, the same whatever language the app is in, so
  /// anyone can find theirs.
  final String nativeName;
}

final languageProvider = NotifierProvider<LanguageController, AppLanguage>(
  LanguageController.new,
);

/// Holds the chosen language and keeps it on the device, so the app opens in
/// the language the user left it in.
class LanguageController extends Notifier<AppLanguage> {
  static const _key = 'app.language';

  @override
  AppLanguage build() {
    final stored = ref.watch(sharedPreferencesProvider)?.getString(_key);
    final language = AppLanguage.values.firstWhere(
      (language) => language.name == stored,
      orElse: () => AppLanguage.es,
    );
    Intl.defaultLocale = language.formatLocale;
    return language;
  }

  Future<void> set(AppLanguage language) async {
    Intl.defaultLocale = language.formatLocale;
    state = language;
    await ref.read(sharedPreferencesProvider)?.setString(_key, language.name);
  }
}
