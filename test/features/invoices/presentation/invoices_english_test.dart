import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/documents/presentation/documents_providers.dart';
import 'package:piso_en_comun/features/invoices/presentation/invoice_providers.dart';
import 'package:piso_en_comun/features/invoices/presentation/invoices_screen.dart';
import 'package:piso_en_comun/l10n/l10n.dart';

import '../../auth/fake_auth_repository.dart';
import '../../documents/fakes.dart';
import '../fake_invoice_repository.dart';

Future<void> _pump(WidgetTester tester, {required bool english}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(
          FakeAuthRepository(
            const SignedIn(AppUser(id: 'paula', email: 'paula@test.local')),
          ),
        ),
        invoiceRepositoryProvider.overrideWithValue(
          FakeInvoiceRepository([december, november]),
        ),
        urlOpenerProvider.overrideWithValue(FakeUrlOpener()),
      ],
      child: MaterialApp(
        locale: english ? const Locale('en') : null,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const InvoicesScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting());
  tearDown(() => Intl.defaultLocale = null);

  // First, so the screen's date formatter is built with no language chosen.
  testWidgets('showing invoice dates does not switch the app language', (
    tester,
  ) async {
    Intl.defaultLocale = null;
    await _pump(tester, english: false);

    expect(find.text('01/12/2026 · 1,00 €'), findsOneWidget);
    expect(Intl.defaultLocale, isNull);
    expect(formatLocale, 'es_ES');
  });

  testWidgets('my invoices speak English with English dates', (tester) async {
    Intl.defaultLocale = 'en';
    await _pump(tester, english: true);

    expect(find.text('My invoices'), findsOneWidget);
    expect(find.text('Invoice PEC-0002'), findsOneWidget);
    expect(find.text('Dec 1, 2026 · €1.00'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.byTooltip('Download PDF'), findsOneWidget);
  });
}
