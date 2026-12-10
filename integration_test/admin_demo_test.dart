// Walks through the admin dashboard on a real device, slowly enough to
// watch: the hidden sign-in, the overview, blocking a flatmate (who then
// cannot sign in), the activity log and unblocking them again. It leaves the
// data as it found it, plus two entries in the audit log.
//
//   flutter test integration_test/admin_demo_test.dart -d <device> \
//     --dart-define-from-file=env/profesor.json \
//     --dart-define=ADMIN_PASSWORD=<admin password>
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:piso_en_comun/app/app.dart';
import 'package:piso_en_comun/app/router.dart';
import 'package:piso_en_comun/main.dart' as app;
import 'package:supabase_flutter/supabase_flutter.dart';

const _adminEmail = 'admin@example.com';
const _adminPassword = String.fromEnvironment('ADMIN_PASSWORD');
const _flatmate = 'Compañero 18';
const _flatmateEmail = 'companero18@example.com';
const _flatmatePassword = 'Piso2026';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  /// Lets real network calls and animations run for [seconds].
  Future<void> settle(WidgetTester tester, [double seconds = 2]) async {
    final end = DateTime.now().add(
      Duration(milliseconds: (seconds * 1000).round()),
    );
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  GoRouter router(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(PisoEnComunApp)))
          .read(routerProvider);

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await settle(tester);
  }

  Future<void> section(WidgetTester tester, String name) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(name),
      ),
    );
    await settle(tester, 3);
  }

  Future<void> adminSignIn(WidgetTester tester) async {
    router(tester).go(adminPath);
    await settle(tester);
    await tester.enterText(find.byKey(const Key('admin-email')), _adminEmail);
    await settle(tester, 1);
    await tester.enterText(
      find.byKey(const Key('admin-password')),
      _adminPassword,
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester, 1);
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await settle(tester, 5);
  }

  Future<void> signOut(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Cerrar sesión'));
    await settle(tester, 3);
  }

  Finder flatmateTile() =>
      find.ancestor(of: find.text(_flatmate), matching: find.byType(ListTile));

  testWidgets('admin dashboard walkthrough', (tester) async {
    expect(
      _adminPassword,
      isNotEmpty,
      reason: 'pass --dart-define=ADMIN_PASSWORD',
    );
    await app.main();
    // Splash and the first session check.
    await settle(tester, 6);
    await Supabase.instance.client.auth.signOut();
    await settle(tester);

    // 1. The hidden entrance and the overview.
    await adminSignIn(tester);
    expect(find.text('Usuarios'), findsWidgets);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -700));
    await settle(tester, 3);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -700));
    await settle(tester, 3);

    // 2. Find the flatmate and block them.
    await section(tester, 'Usuarios');
    await tester.enterText(find.byType(TextField), 'Compañero 18');
    await settle(tester);
    await tester.tap(
      find.descendant(of: flatmateTile(), matching: find.text('Bloquear')),
    );
    await settle(tester);
    expect(find.text('¿Bloquear a $_flatmate?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Bloquear'));
    await settle(tester, 3);
    expect(
      find.descendant(of: flatmateTile(), matching: find.text('Bloqueado')),
      findsOneWidget,
    );

    // 3. The blocked flatmate cannot sign in.
    await signOut(tester);
    router(tester).go('/login');
    await settle(tester);
    await tester.enterText(find.byKey(const Key('email')), _flatmateEmail);
    await tester.enterText(
      find.byKey(const Key('password')),
      _flatmatePassword,
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester, 1);
    await tester.ensureVisible(find.byKey(const Key('submit')));
    await tester.tap(find.byKey(const Key('submit')));
    await settle(tester, 4);
    expect(find.textContaining('Tu cuenta está bloqueada'), findsOneWidget);
    await settle(tester, 2);

    // 4. Back as admin: the activity log, then unblock.
    await adminSignIn(tester);
    await section(tester, 'Actividad');
    expect(find.text('Bloqueó a $_flatmate'), findsWidgets);
    await section(tester, 'Usuarios');
    await tester.enterText(find.byType(TextField), 'Compañero 18');
    await settle(tester);
    await tester.tap(
      find.descendant(of: flatmateTile(), matching: find.text('Desbloquear')),
    );
    await settle(tester, 3);
    expect(
      find.descendant(of: flatmateTile(), matching: find.text('Activo')),
      findsOneWidget,
    );

    // 5. Flats, filtered to the archived ones.
    await section(tester, 'Pisos');
    await tapText(tester, 'Archivados (2)');
    await settle(tester, 2);
    await section(tester, 'Actividad');
    expect(find.text('Desbloqueó a $_flatmate'), findsWidgets);
    await settle(tester, 2);

    // 6. Every invoice, read-only.
    await section(tester, 'Facturas');
    expect(find.textContaining('no se pueden borrar'), findsOneWidget);
    expect(find.textContaining('Compañero 1'), findsWidgets);
    await settle(tester, 3);
    await signOut(tester);

    // 7. A flatmate finds their own invoice in the profile.
    router(tester).go('/login');
    await settle(tester);
    await tester.enterText(
      find.byKey(const Key('email')),
      'companero1@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('password')),
      _flatmatePassword,
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester, 1);
    await tester.ensureVisible(find.byKey(const Key('submit')));
    await tester.tap(find.byKey(const Key('submit')));
    await settle(tester, 4);
    router(tester).push('/invoices');
    await settle(tester, 4);
    expect(find.textContaining('Factura '), findsWidgets);
    expect(find.byTooltip('Descargar PDF'), findsWidgets);
    await settle(tester, 4);
  });
}
