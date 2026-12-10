import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/app/theme.dart';
import 'package:piso_en_comun/core/widgets/glow.dart';
import 'package:piso_en_comun/features/admin/presentation/admin_providers.dart';
import 'package:piso_en_comun/features/admin/presentation/admin_screen.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/documents/presentation/documents_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../auth/fake_auth_repository.dart';
import '../../documents/fakes.dart';
import '../fake_admin_repository.dart';

const _admin = SignedIn(AppUser(id: 'admin', email: 'admin@test.local'));
late FakeUrlOpener opener;

Future<(FakeAdminRepository, FakeAuthRepository)> _pump(
  WidgetTester tester, {
  bool admin = true,
  AuthStatus status = _admin,
  Size size = const Size(400, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = FakeAdminRepository(
    admin: admin,
    users: [adminUser, anaUser, marcosUser],
    flats: [malasana, oviedo],
    invoiceList: [paulaInvoice, anaInvoice],
  );
  final auth = FakeAuthRepository(status);
  opener = FakeUrlOpener();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        adminRepositoryProvider.overrideWithValue(repo),
        urlOpenerProvider.overrideWithValue(opener),
      ],
      child: const MaterialApp(home: AdminScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return (repo, auth);
}

/// Opens a section from the navigation bar or rail.
Future<void> _go(WidgetTester tester, String section) async {
  final nav = find.byWidgetPredicate(
    (w) => w is NavigationBar || w is NavigationRail,
  );
  await tester.tap(find.descendant(of: nav, matching: find.text(section)));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  testWidgets('the admin area is orange, unlike the rest of the app', (
    tester,
  ) async {
    await _pump(tester);
    final orange = buildTheme(Brightness.light, AppPalette.ember);

    final scheme = Theme.of(tester.element(find.text('Resumen').first))
        .colorScheme;
    expect(scheme.primary, orange.colorScheme.primary);
  });

  testWidgets('the admin paints its own orange backdrop over the app one', (
    tester,
  ) async {
    await _pump(tester);

    final backdrop = find.descendant(
      of: find.byType(AdminScreen),
      matching: find.byType(GlowBackdrop),
    );
    expect(backdrop, findsOneWidget);
    expect(
      GlowColors.of(tester.element(backdrop)).glowPrimary,
      GlowColors.resolve(Brightness.light, AppPalette.ember).glowPrimary,
    );
  });

  testWidgets('the admin sign-in is orange too', (tester) async {
    await _pump(tester, status: const SignedOut());
    final orange = buildTheme(Brightness.light, AppPalette.ember);

    final scheme = Theme.of(
      tester.element(find.text('Acceso de administración').first),
    ).colorScheme;
    expect(scheme.primary, orange.colorScheme.primary);
  });

  group('invoices', () {
    testWidgets('lists every invoice with holder, amount, state and email', (
      tester,
    ) async {
      await _pump(tester);
      await _go(tester, 'Facturas');

      expect(find.text('PEC-0002 · Paula'), findsOneWidget);
      expect(find.text('PEC-0001 · Cuenta eliminada'), findsOneWidget);
      expect(find.textContaining('1,00\u00a0€ · paula@test.local'), findsOneWidget);
      expect(find.text('Pagada · enviada por correo'), findsOneWidget);
      expect(find.text('Pendiente'), findsOneWidget);
      expect(find.textContaining('no se pueden borrar'), findsOneWidget);
      expect(find.byTooltip('Eliminar'), findsNothing);
    });

    testWidgets('the admin downloads an invoice', (tester) async {
      await _pump(tester);
      await _go(tester, 'Facturas');

      await tester.tap(find.byTooltip('Descargar PDF'));
      await tester.pumpAndSettle();

      expect(opener.opened, [
        Uri.parse('https://pay.stripe.com/invoice/2/pdf'),
      ]);
    });

    testWidgets('the search finds an invoice by number or holder', (
      tester,
    ) async {
      await _pump(tester);
      await _go(tester, 'Facturas');

      await tester.enterText(find.byType(TextField), 'paula');
      await tester.pumpAndSettle();

      expect(find.text('PEC-0002 · Paula'), findsOneWidget);
      expect(find.text('PEC-0001 · Cuenta eliminada'), findsNothing);
    });
  });

  group('access', () {
    testWidgets('without a session it asks for the admin credentials', (
      tester,
    ) async {
      final (_, auth) = await _pump(tester, status: const SignedOut());

      expect(find.text('Acceso de administración'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('admin-email')),
        'admin@test.local',
      );
      await tester.enterText(
        find.byKey(const Key('admin-password')),
        'secreto',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
      await tester.pumpAndSettle();

      expect(auth.signInCalls, 1);
    });

    testWidgets('an ordinary account is told it is not an admin account', (
      tester,
    ) async {
      final (_, auth) = await _pump(tester, admin: false);

      expect(find.text('Esta cuenta no es de administración.'), findsOneWidget);
      expect(find.text('Resumen'), findsNothing);
      await tester.tap(find.text('Cerrar sesión'));
      await tester.pumpAndSettle();
      expect(auth.currentStatus, isA<SignedOut>());
    });

    testWidgets('the admin can sign out from the dashboard', (tester) async {
      final (_, auth) = await _pump(tester);

      await tester.tap(find.byTooltip('Cerrar sesión'));
      await tester.pumpAndSettle();
      expect(auth.currentStatus, isA<SignedOut>());
    });
  });

  group('overview', () {
    testWidgets('shows the totals with their trend', (tester) async {
      await _pump(tester);

      Finder kpi(String label) => find.byKey(ValueKey('kpi-$label'));
      expect(
        find.descendant(of: kpi('Usuarios'), matching: find.text('3')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: kpi('Usuarios'),
          matching: find.text('6 nuevos en 30 días · +50 %'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: kpi('Pisos'),
          matching: find.text('3 activos · 1 próximo · 1 archivado'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: kpi('Gastos este mes'),
          matching: find.text('−10 % frente al mes anterior'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: kpi('Averías abiertas'), matching: find.text('2')),
        findsOneWidget,
      );
    });

    testWidgets('charts the signups and expenses of the last months', (
      tester,
    ) async {
      await _pump(tester);

      await tester.scrollUntilVisible(find.text('Altas por mes'), 200);
      expect(find.text('Altas por mes'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Gastos por mes'), 200);
      expect(find.text('Gastos por mes'), findsOneWidget);
    });
  });

  group('users', () {
    testWidgets('search finds users by name or email', (tester) async {
      await _pump(tester);
      await _go(tester, 'Usuarios');

      await tester.enterText(find.byType(TextField), 'marcos@');
      await tester.pumpAndSettle();

      expect(find.text('Marcos'), findsOneWidget);
      expect(find.text('Ana'), findsNothing);
    });

    testWidgets('the blocked filter shows only blocked accounts', (
      tester,
    ) async {
      await _pump(tester);
      await _go(tester, 'Usuarios');

      await tester.tap(find.widgetWithText(FilterChip, 'Bloqueados (1)'));
      await tester.pumpAndSettle();

      expect(find.text('Marcos'), findsOneWidget);
      expect(find.text('Ana'), findsNothing);
    });

    testWidgets('blocking asks first, and unblocking does not', (tester) async {
      final (repo, _) = await _pump(tester);
      await _go(tester, 'Usuarios');

      final ana = find.ancestor(
        of: find.text('Ana'),
        matching: find.byType(ListTile),
      );
      await tester.tap(
        find.descendant(of: ana, matching: find.text('Bloquear')),
      );
      await tester.pumpAndSettle();
      expect(find.text('¿Bloquear a Ana?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Bloquear'));
      await tester.pumpAndSettle();
      expect(repo.user('ana').isBlocked, isTrue);

      await tester.tap(
        find.descendant(of: ana, matching: find.text('Desbloquear')),
      );
      await tester.pumpAndSettle();
      expect(repo.user('ana').isBlocked, isFalse);
    });

    testWidgets('deleting an account asks first and logs it', (tester) async {
      final (repo, _) = await _pump(tester);
      await _go(tester, 'Usuarios');

      final ana = find.ancestor(
        of: find.text('Ana'),
        matching: find.byType(ListTile),
      );
      await tester.tap(
        find.descendant(of: ana, matching: find.byTooltip('Eliminar cuenta')),
      );
      await tester.pumpAndSettle();
      expect(find.text('¿Eliminar la cuenta de Ana?'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Cancelar'));
      await tester.pumpAndSettle();
      expect(repo.hasUser('ana'), isTrue);

      await tester.tap(
        find.descendant(of: ana, matching: find.byTooltip('Eliminar cuenta')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Eliminar cuenta'));
      await tester.pumpAndSettle();

      expect(repo.hasUser('ana'), isFalse);
      expect(find.text('Ana'), findsNothing);

      await _go(tester, 'Actividad');
      expect(find.text('Eliminó la cuenta de Ana'), findsOneWidget);
    });

    testWidgets('an admin account cannot be deleted from the list', (
      tester,
    ) async {
      await _pump(tester);
      await _go(tester, 'Usuarios');

      final tile = find.ancestor(
        of: find.text('Dueño de la app'),
        matching: find.byType(ListTile),
      );
      expect(
        find.descendant(of: tile, matching: find.byTooltip('Eliminar cuenta')),
        findsNothing,
      );
    });

    testWidgets('an admin account offers no block action', (tester) async {
      await _pump(tester);
      await _go(tester, 'Usuarios');

      final tile = find.ancestor(
        of: find.text('Dueño de la app'),
        matching: find.byType(ListTile),
      );
      expect(
        find.descendant(of: tile, matching: find.text('Bloquear')),
        findsNothing,
      );
      expect(
        find.descendant(of: tile, matching: find.text('Admin')),
        findsOneWidget,
      );
    });

    testWidgets('a refused action explains why', (tester) async {
      final (repo, _) = await _pump(tester);
      repo.actionError = const PostgrestException(
        message: 'cannot_block_admin',
      );
      await _go(tester, 'Usuarios');

      final ana = find.ancestor(
        of: find.text('Ana'),
        matching: find.byType(ListTile),
      );
      await tester.tap(
        find.descendant(of: ana, matching: find.text('Bloquear')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Bloquear'));
      await tester.pumpAndSettle();

      expect(
        find.text('No se puede bloquear a otra cuenta de administración.'),
        findsOneWidget,
      );
    });

    testWidgets('a laptop window lists users in a table', (tester) async {
      await _pump(tester, size: const Size(1400, 900));
      await _go(tester, 'Usuarios');

      expect(find.byType(DataTable), findsOneWidget);
      expect(find.text('Último acceso'), findsOneWidget);
      expect(find.text('ana@test.local'), findsOneWidget);
    });
  });

  group('flats', () {
    testWidgets('the archived filter shows only archived flats', (
      tester,
    ) async {
      await _pump(tester);
      await _go(tester, 'Pisos');

      await tester.tap(find.widgetWithText(FilterChip, 'Archivados (1)'));
      await tester.pumpAndSettle();

      expect(find.text('Piso en Oviedo'), findsOneWidget);
      expect(find.text('Piso Malasaña'), findsNothing);
    });

    testWidgets('the admin archives and reopens a flat', (tester) async {
      final (repo, _) = await _pump(tester);
      await _go(tester, 'Pisos');

      final tile = find.ancestor(
        of: find.text('Piso Malasaña'),
        matching: find.byType(ListTile),
      );
      await tester.tap(
        find.descendant(of: tile, matching: find.byTooltip('Acciones')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Archivar'));
      await tester.pumpAndSettle();
      expect(repo.flat('malasana')!.isArchived, isTrue);

      await tester.tap(
        find.descendant(of: tile, matching: find.byTooltip('Acciones')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reabrir'));
      await tester.pumpAndSettle();
      expect(repo.flat('malasana')!.isArchived, isFalse);
    });

    testWidgets('the admin deletes a flat after confirming', (tester) async {
      final (repo, _) = await _pump(tester);
      await _go(tester, 'Pisos');

      final tile = find.ancestor(
        of: find.text('Piso Malasaña'),
        matching: find.byType(ListTile),
      );
      await tester.tap(
        find.descendant(of: tile, matching: find.byTooltip('Acciones')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eliminar'));
      await tester.pumpAndSettle();
      expect(find.text('¿Eliminar «Piso Malasaña»?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
      await tester.pumpAndSettle();

      expect(repo.flat('malasana'), isNull);
      expect(find.text('Piso Malasaña'), findsNothing);
    });
  });

  testWidgets('the activity log lists every moderation action', (tester) async {
    final (repo, _) = await _pump(tester);
    await repo.setUserBlocked('ana', blocked: true);
    await repo.deleteFlat('malasana');
    await _go(tester, 'Actividad');

    expect(find.text('Bloqueó a Ana'), findsOneWidget);
    expect(find.text('Eliminó «Piso Malasaña»'), findsOneWidget);
  });
}
