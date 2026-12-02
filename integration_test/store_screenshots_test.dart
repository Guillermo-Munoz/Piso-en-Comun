// Captures the Google Play Store screenshots from the real app, connected to
// Supabase, with the demo accounts. Read-only; run
// `dart run tool/seed_store_photos.dart <photos>` first so the demo flats
// have covers and breakdowns.
//
//   SHOTS_DIR=build/screenshots/store flutter drive -d <device> \
//     --driver=test_driver/screenshots_driver.dart \
//     --target=integration_test/store_screenshots_test.dart \
//     --dart-define-from-file=env/dev.json
import 'dart:convert';
import 'dart:ui' as ui;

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

  /// Lets real network calls, images and animations run for [seconds].
  Future<void> settle(WidgetTester tester, [double seconds = 3]) async {
    final end = DateTime.now().add(
      Duration(milliseconds: (seconds * 1000).round()),
    );
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  Future<void> shot(WidgetTester tester, String name, [double wait = 4]) async {
    await settle(tester, wait);
    final view = tester.binding.renderViews.first;
    // ignore: invalid_use_of_protected_member
    final layer = view.layer! as OffsetLayer;
    final image = await layer.toImage(
      Offset.zero & view.flutterView.physicalSize,
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    shots[name] = base64Encode(bytes!.buffer.asUint8List());
  }

  GoRouter router(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(PisoEnComunApp)))
          .read(routerProvider);

  /// Signs in through the client: the screenshots do not show the login
  /// form, and the app follows the session change like after a real login.
  Future<void> signIn(WidgetTester tester, String email) async {
    final auth = Supabase.instance.client.auth;
    await auth.signOut();
    await settle(tester, 2);
    await auth.signInWithPassword(email: email, password: _password);
    await settle(tester, 4);
  }

  Future<void> go(
    WidgetTester tester,
    String path,
    String name, [
    double wait = 4,
  ]) async {
    router(tester).go(path);
    await shot(tester, name, wait);
  }

  testWidgets('capture the Play Store screens', (tester) async {
    // Play wants phone screenshots in 9:16; lay the app out at 1080x1920
    // whatever the phone's real screen is.
    tester.view.physicalSize = const Size(1080, 1920);
    addTearDown(tester.view.resetPhysicalSize);
    await app.main();
    await settle(tester, 3);
    final client = Supabase.instance.client;

    // Welcome, without a session.
    await client.auth.signOut();
    await settle(tester, 2);
    router(tester).go('/welcome');
    await shot(tester, '01_portada', 5);

    // Ana: two flats with their covers.
    await signIn(tester, 'ana.demo@example.com');
    await go(tester, '/flats', '02_mis_pisos', 6);

    // Paula, owner of the Madrid flat.
    await signIn(tester, 'paula.demo@example.com');
    final flats = await client.from('flats').select('id, title');
    final lavapies =
        flats.firstWhere((f) => (f['title'] as String).contains('Lavapi'))['id']
            as String;
    final tap = await client
        .from('flat_issues')
        .select('id')
        .eq('flat_id', lavapies)
        .ilike('title', 'Gotea%')
        .single();

    await go(tester, '/flats/$lavapies', '03_piso', 6);
    await go(tester, '/flats/$lavapies/agenda', '04_agenda');
    await go(tester, '/flats/$lavapies/expenses', '05_gastos');
    await tester.tap(find.text('Resumen'));
    await shot(tester, '06_saldos');
    await go(tester, '/flats/$lavapies/issues', '07_averias', 6);
    await go(tester, '/flats/$lavapies/issues/${tap['id']}', '08_averia', 6);

    await client.auth.signOut();
    binding.reportData = {'screenshots': shots};
  });
}
