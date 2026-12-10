import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:piso_en_comun/app/appearance.dart';
import 'package:piso_en_comun/app/language.dart';
import 'package:piso_en_comun/app/theme.dart';
import 'package:piso_en_comun/core/errors/app_exceptions.dart';
import 'package:piso_en_comun/core/errors/error_messages.dart';
import 'package:piso_en_comun/core/formatting/dates.dart';
import 'package:piso_en_comun/core/money/money.dart';
import 'package:piso_en_comun/features/auth/domain/auth_failure.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_messages.dart';
import 'package:piso_en_comun/features/auth/presentation/validators.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUpAll(() => initializeDateFormatting());
  tearDown(() => Intl.defaultLocale = null);

  Future<void> chooseEnglish() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    await container.read(languageProvider.notifier).set(AppLanguage.en);
  }

  test('texts built outside widgets follow English', () async {
    await chooseEnglish();

    expect(validateEmail(''), 'Enter your email.');
    expect(
      validateNewPassword('short'),
      'The password must be at least 8 characters long.',
    );
    expect(
      userMessageFor(const NotFoundException()),
      "It doesn't exist or you no longer have access.",
    );
    expect(
      userMessageFor(const PostgrestException(message: 'flat_archived')),
      'The flat is archived: it can only be viewed.',
    );
    expect(
      authFailureMessage(AuthFailure.invalidCredentials),
      'The email or password is incorrect.',
    );
    expect(
      sessionExpiredMessage,
      'Your session has expired. Please sign in again.',
    );
    expect(AppPalette.ocean.label, 'Ocean');
  });

  test('dates and amounts follow English', () async {
    await chooseEnglish();

    expect(formatDate(DateTime(2026, 9, 1)), 'Sep 1, 2026');
    expect(formatLongDate(DateTime(2026, 10, 6)), 'Tuesday, Oct 6, 2026');
    expect(formatCents(123456789), '€1,234,567.89');
    expect(formatCents(-4200, signed: true), '−€42.00');
    expect(formatCentsForInput(123456), '1234.56');
    expect(tryParseEurosToCents(formatCentsForInput(123456)), 123456);
  });

  test('Spanish stays the default for texts, dates and amounts', () {
    expect(validateEmail(''), 'Introduce tu correo.');
    expect(AppPalette.ocean.label, 'Océano');
    expect(formatDate(DateTime(2026, 9, 1)), '1 sept 2026');
    expect(formatCents(123456789), '1.234.567,89 €');
  });

  test('formatting without a locale elsewhere does not switch to English', () {
    // intl fills the unset default locale with the system one here.
    DateFormat('dd/MM/yyyy').format(DateTime(2026, 12, 1));

    expect(formatDate(DateTime(2026, 9, 1)), '1 sept 2026');
    expect(formatCents(100), '1,00 €');
  });
}
