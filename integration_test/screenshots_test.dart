// Captures the real app, connected to Supabase, for the delivery evidence.
// Read-only: it signs in with the demo accounts and only navigates.
//
//   SHOTS_DIR=build/screenshots/mobile flutter drive -d <device> \
//     --driver=test_driver/screenshots_driver.dart \
//     --target=integration_test/screenshots_test.dart \
//     --dart-define-from-file=env/profesor.json \
//     --dart-define=ADMIN_PASSWORD=<admin password>
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:piso_en_comun/app/app.dart';
import 'package:piso_en_comun/app/router.dart';
import 'package:piso_en_comun/main.dart' as app;
import 'package:supabase_flutter/supabase_flutter.dart';

const _password = 'Piso2026';

/// Optional: with it, the run also captures the administration panel.
const _adminPassword = String.fromEnvironment('ADMIN_PASSWORD');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final shots = <String, String>{};

  /// Lets real network calls and animations run for [seconds].
  Future<void> settle(WidgetTester tester, [double seconds = 3]) async {
    final end = DateTime.now().add(
      Duration(milliseconds: (seconds * 1000).round()),
    );
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await settle(tester);
    final view = tester.binding.renderViews.first;
    // ignore: invalid_use_of_protected_member
    final layer = view.layer! as OffsetLayer;
    // The root layer already scales by the device pixel ratio, so the image
    // is taken at the physical size with no extra scaling.
    final image = await layer.toImage(
      Offset.zero & view.flutterView.physicalSize,
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    shots[name] = base64Encode(bytes!.buffer.asUint8List());
  }

  GoRouter router(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(PisoEnComunApp)))
          .read(routerProvider);

  Future<void> signIn(
    WidgetTester tester,
    String email, {
    String? capture,
    String password = _password,
    String path = '/login',
  }) async {
    await Supabase.instance.client.auth.signOut();
    await settle(tester, 2);
    // Signed out, the app lands on /welcome; the form lives on /login.
    router(tester).go(path);
    await settle(tester, 2);
    // The admin sign-in has its own field keys.
    final prefix = path == adminPath ? 'admin-' : '';
    final emailField = find.byKey(Key('${prefix}email'));
    // A slow phone may still be finishing the splash or the sign-out.
    for (var i = 0; i < 30 && emailField.evaluate().isEmpty; i++) {
      await settle(tester, 1);
    }
    await tester.enterText(emailField, email);
    await tester.enterText(find.byKey(Key('${prefix}password')), password);
    FocusManager.instance.primaryFocus?.unfocus();
    if (capture != null) await shot(tester, capture);
    // The submit button can sit below the fold on a phone, so sign in through
    // the client; the app follows the session change like after a tap.
    await Supabase.instance.client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    await settle(tester, 5);
  }

  Future<void> go(WidgetTester tester, String path, String name) async {
    router(tester).go(path);
    await shot(tester, name);
  }

  testWidgets('capture the demo screens', (tester) async {
    await app.main();
    await settle(tester, 3);
    final client = Supabase.instance.client;

    // Owner: Paula, in the flat she owns.
    await signIn(tester, 'paula.demo@example.com', capture: '01_login');
    await shot(tester, '02_mis_pisos');

    final flats = await client.from('flats').select('id, title');
    String flatNamed(String part) =>
        flats.firstWhere((f) => (f['title'] as String).contains(part))['id']
            as String;
    final flat = flatNamed('Malasa');
    final archived = flatNamed('Oviedo');
    final expense = await client
        .from('expenses')
        .select('id')
        .eq('flat_id', flat)
        .order('amount_cents', ascending: false)
        .limit(1)
        .single();
    final reader = await client
        .from('flat_members')
        .select('profiles(display_name)')
        .eq('flat_id', flat)
        .eq('role', 'reader')
        .limit(1)
        .single();
    final readerName =
        (reader['profiles'] as Map<String, dynamic>)['display_name'] as String;
    final readerNumber = RegExp(r'\d+').firstMatch(readerName)!.group(0);

    await go(tester, '/flats/$flat', '03_piso');
    await go(tester, '/flats/$flat/agenda', '04_agenda');
    await go(tester, '/flats/$flat/expenses', '05_gastos');
    await tester.tap(find.text('Resumen'));
    await shot(tester, '06_resumen_saldos');
    await tester.tap(find.text('Estadísticas'));
    await shot(tester, '07_estadisticas');
    await go(
      tester,
      '/flats/$flat/expenses/${expense['id']}',
      '08_detalle_gasto',
    );
    await go(
      tester,
      '/flats/$flat/expenses/recurring',
      '09_gastos_recurrentes',
    );
    await go(tester, '/flats/$flat/documents', '10_documentos');
    await go(tester, '/flats/$flat/issues', '11_averias');
    await go(tester, '/flats/$flat/members', '12_miembros');
    await go(tester, '/flats/$flat/invite', '13_invitar');
    await go(tester, '/join', '14_unirse');
    await go(tester, '/flats/$archived', '15_piso_archivado');
    await go(tester, '/flats/$archived/closing', '16_cierre_del_periodo');
    await go(tester, '/profile', '17_perfil');
    await go(tester, '/invoices', '18_mis_facturas');

    // Reader: the same flat without editing actions.
    await signIn(tester, 'companero$readerNumber@example.com');
    await go(tester, '/flats/$flat', '19_lector_piso');
    await go(tester, '/flats/$flat/agenda', '20_lector_agenda');

    // Outsider: Lucía belongs to no flat and cannot open its documents.
    await signIn(tester, 'lucia.demo@example.com');
    await shot(tester, '21_ajena_mis_pisos');
    await go(tester, '/flats/$flat/documents', '22_ajena_documentos');

    if (_adminPassword.isNotEmpty) {
      await signIn(
        tester,
        'admin@example.com',
        password: _adminPassword,
        path: adminPath,
        capture: '23_admin_login',
      );
      await go(tester, adminPath, '24_admin_resumen');
    }

    await client.auth.signOut();
    binding.reportData = {'screenshots': shots};
  });
}
