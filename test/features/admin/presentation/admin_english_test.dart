import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:piso_en_comun/features/admin/presentation/admin_providers.dart';
import 'package:piso_en_comun/features/admin/presentation/admin_screen.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/documents/presentation/documents_providers.dart';
import 'package:piso_en_comun/l10n/app_localizations.dart';

import '../../auth/fake_auth_repository.dart';
import '../../documents/fakes.dart';
import '../fake_admin_repository.dart';

const _admin = SignedIn(AppUser(id: 'admin', email: 'admin@test.local'));

Future<FakeAdminRepository> _pump(
  WidgetTester tester, {
  Size size = const Size(1400, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = FakeAdminRepository(
    admin: true,
    users: [adminUser, anaUser, marcosUser],
    flats: [malasana, oviedo],
    invoiceList: [paulaInvoice, anaInvoice],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(_admin)),
        adminRepositoryProvider.overrideWithValue(repo),
        urlOpenerProvider.overrideWithValue(FakeUrlOpener()),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: AdminScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

Future<void> _go(WidgetTester tester, String section) async {
  final nav = find.byWidgetPredicate(
    (w) => w is NavigationBar || w is NavigationRail,
  );
  await tester.tap(find.descendant(of: nav, matching: find.text(section)));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting());
  setUp(() => Intl.defaultLocale = 'en');
  tearDown(() => Intl.defaultLocale = null);

  testWidgets('the overview speaks English', (tester) async {
    await _pump(tester);

    expect(find.text('Overview'), findsWidgets);
    expect(find.text('Users'), findsWidgets);
    expect(find.text('6 new in 30 days · +50%'), findsOneWidget);
    expect(find.text('3 active · 1 upcoming · 1 archived'), findsOneWidget);
    expect(find.text('Expenses this month'), findsOneWidget);
    expect(find.text('−10% vs. last month'), findsOneWidget);
    expect(find.text('135 expenses recorded in total'), findsOneWidget);
    expect(find.text('Sign-ups per month'), findsOneWidget);
    expect(find.text('Recent activity'), findsOneWidget);
    expect(find.text('No moderation actions yet.'), findsOneWidget);
  });

  testWidgets('the users table speaks English with English dates', (
    tester,
  ) async {
    await _pump(tester);
    await _go(tester, 'Users');

    expect(find.text('Last sign-in'), findsOneWidget);
    expect(find.text('Sep 2, 2026'), findsOneWidget);
    expect(find.text('Dec 1, 2026'), findsOneWidget);
    expect(find.text('Never'), findsWidgets);
    expect(find.text('Blocked (1)'), findsOneWidget);
    expect(find.text('Block'), findsOneWidget);
    expect(find.text('Unblock'), findsOneWidget);
  });

  testWidgets('moderation dialogs and the log speak English', (tester) async {
    await _pump(tester, size: const Size(400, 900));
    await _go(tester, 'Users');

    await tester.tap(find.text('Block'));
    await tester.pumpAndSettle();
    expect(find.text('Block Ana?'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Block'));
    await tester.pumpAndSettle();

    await _go(tester, 'Activity');
    expect(find.text('Blocked Ana'), findsOneWidget);
  });

  testWidgets('admin invoices speak English', (tester) async {
    await _pump(tester);
    await _go(tester, 'Invoices');

    expect(find.text('Paid · emailed'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(
      find.textContaining('Issued invoices cannot be deleted'),
      findsOneWidget,
    );
    expect(find.textContaining('Dec 1, 2026 · €1.00'), findsOneWidget);
  });
}
