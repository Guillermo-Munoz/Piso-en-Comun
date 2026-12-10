import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:piso_en_comun/app/appearance.dart';
import 'package:piso_en_comun/app/language.dart';
import 'package:piso_en_comun/app/language_sheet.dart';
import 'package:piso_en_comun/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _container(Map<String, Object> stored) async {
  SharedPreferences.setMockInitialValues(stored);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(container.dispose);
  return container;
}

/// A screen that shows one translated text, so a test can see which
/// language the app is in.
class _Probe extends StatelessWidget {
  const _Probe();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(actions: const [LanguageButton()]),
    body: Text(context.l10n.languageTitle),
  );
}

class _LocalizedApp extends ConsumerWidget {
  const _LocalizedApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp(
    locale: ref.watch(languageProvider).locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: const _Probe(),
  );
}

void main() {
  tearDown(() => Intl.defaultLocale = null);

  test('starts in Spanish when nothing was chosen', () async {
    final container = await _container({});

    expect(container.read(languageProvider), AppLanguage.es);
    expect(formatLocale, 'es_ES');
  });

  test('restores the language saved earlier', () async {
    final container = await _container({'app.language': 'en'});

    expect(container.read(languageProvider), AppLanguage.en);
    expect(formatLocale, 'en');
  });

  test('ignores an unknown stored language', () async {
    final container = await _container({'app.language': 'klingon'});

    expect(container.read(languageProvider), AppLanguage.es);
  });

  test('keeps the chosen language on the device', () async {
    final container = await _container({});

    await container.read(languageProvider.notifier).set(AppLanguage.en);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app.language'), 'en');
    expect(container.read(languageProvider), AppLanguage.en);
  });

  test('texts outside widgets follow the chosen language', () async {
    final container = await _container({});
    expect(currentL10n.languageTitle, 'Idioma');

    await container.read(languageProvider.notifier).set(AppLanguage.en);

    expect(currentL10n.languageTitle, 'Language');
  });

  test('a system locale picked up elsewhere does not switch to English', () {
    Intl.defaultLocale = 'en_US';

    expect(currentL10n.languageTitle, 'Idioma');
    expect(formatLocale, 'es_ES');
  });

  testWidgets('without localizations the texts fall back to Spanish', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(builder: (context) => Text(context.l10n.languageTitle)),
      ),
    );

    expect(find.text('Idioma'), findsOneWidget);
  });

  testWidgets('the language button switches the app to English and back', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const _LocalizedApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Idioma'), findsOneWidget);

    await tester.tap(find.byTooltip('Idioma'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Language'), findsWidgets);
    expect(prefs.getString('app.language'), 'en');

    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();

    expect(find.text('Idioma'), findsWidgets);
    expect(prefs.getString('app.language'), 'es');
  });
}
