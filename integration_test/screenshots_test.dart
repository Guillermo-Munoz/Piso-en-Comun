// Captures the real app, connected to Supabase, for the delivery evidence.
// Read-only: it signs in with the demo accounts and only navigates.
//
//   SHOTS_DIR=build/screenshots/mobile flutter drive -d <device> \
//     --driver=test_driver/screenshots_driver.dart \
//     --target=integration_test/screenshots_test.dart \
//     --dart-define-from-file=env/dev.json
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

const _password = 'PisoDemo-2026';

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

  GoRouter router(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(PisoEnComunApp)),
  ).read(routerProvider);

  Future<void> signIn(WidgetTester tester, String email, {String? capture}) async {
    await Supabase.instance.client.auth.signOut();
    await settle(tester, 2);
    // Signed out, the app lands on /welcome; the form lives on /login.
    router(tester).go('/login');
    await settle(tester, 2);
    await tester.enterText(find.byKey(const Key('email')), email);
    await tester.enterText(find.byKey(const Key('password')), _password);
    FocusManager.instance.primaryFocus?.unfocus();
    if (capture != null) await shot(tester, capture);
    // The submit button can sit below the fold on a phone, so sign in through
    // the client; the app follows the session change like after a tap.
    await Supabase.instance.client.auth.signInWithPassword(
      email: email,
      password: _password,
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

    // Owner: Paula.
    await signIn(tester, 'paula.demo@example.com', capture: '01_login');
    await shot(tester, '02_mis_pisos_paula');

    final flats = await client.from('flats').select('id, title');
    final lavapies = flats.firstWhere(
      (f) => (f['title'] as String).contains('Lavapi'),
    )['id'] as String;
    final expense = await client
        .from('expenses')
        .select('id')
        .eq('flat_id', lavapies)
        .order('amount_cents', ascending: false)
        .limit(1)
        .single();

    await go(tester, '/flats/$lavapies', '03_piso_detalle');
    await go(tester, '/flats/$lavapies/agenda', '04_agenda');
    await go(tester, '/flats/$lavapies/expenses', '05_gastos');
    await tester.tap(find.text('Resumen'));
    await shot(tester, '06_resumen_saldos');
    await go(
      tester,
      '/flats/$lavapies/expenses/${expense['id']}',
      '07_detalle_gasto',
    );
    await go(tester, '/flats/$lavapies/documents', '08_documentos');
    await go(tester, '/flats/$lavapies/members', '09_miembros');
    await go(tester, '/flats/$lavapies/invite', '10_invitar');
    await go(tester, '/join', '11_unirse_con_codigo');
    await go(tester, '/flats/$lavapies/closing', '12_cierre_piso_activo');

    // Reader: Marcos sees the same flat without editing actions.
    await signIn(tester, 'marcos.demo@example.com');
    await go(tester, '/flats/$lavapies', '13_lector_piso');
    await go(tester, '/flats/$lavapies/agenda', '14_lector_agenda');

    // Outsider: Lucía belongs to no flat and cannot open its documents.
    await signIn(tester, 'lucia.demo@example.com');
    await shot(tester, '15_ajena_mis_pisos');
    await go(tester, '/flats/$lavapies/documents', '16_ajena_documentos');

    // Closing of a period: only shown when the account has an archived flat.
    // Ana owns the demo flat that gets archived ("Verano en Cádiz").
    await signIn(tester, 'ana.demo@example.com');
    final archived = await client
        .from('flats')
        .select('id')
        .not('archived_at', 'is', null)
        .limit(1);
    if (archived.isNotEmpty) {
      final id = archived.first['id'] as String;
      await go(tester, '/flats/$id', '17_piso_archivado');
      await go(tester, '/flats/$id/closing', '18_cierre_del_periodo');
    }

    await client.auth.signOut();
    binding.reportData = {'screenshots': shots};
  });
}
