import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:piso_en_comun/app/language_sheet.dart';
import 'package:piso_en_comun/core/widgets/glow.dart';
import 'package:piso_en_comun/features/auth/domain/auth_failure.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/auth/presentation/welcome_screen.dart';

import '../fake_auth_repository.dart';

Future<void> _pump(
  WidgetTester tester, {
  Brightness? brightness,
  bool google = false,
  FakeAuthRepository? auth,
}) async {
  final router = GoRouter(
    initialLocation: '/welcome',
    routes: [
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(
        path: '/login',
        builder: (_, _) => const Scaffold(body: Text('Pantalla de login')),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        googleSignInAvailableProvider.overrideWithValue(google),
        authRepositoryProvider.overrideWithValue(auth ?? FakeAuthRepository()),
      ],
      child: MaterialApp.router(
        theme: ThemeData(brightness: brightness ?? Brightness.light),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

bool _showsAsset(WidgetTester tester, String name) => tester
    .widgetList<Image>(find.byType(Image))
    .any((image) => (image.image as AssetImage).assetName == name);

void main() {
  testWidgets('"Inicio" opens the login screen', (tester) async {
    await _pump(tester);

    expect(find.text('Piso en Común'), findsOneWidget);
    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();

    expect(find.text('Pantalla de login'), findsOneWidget);
  });

  testWidgets('offers the language on a filled pill with a globe and the '
      'current language', (tester) async {
    await _pump(tester);

    final button = find.byType(LanguageButton);
    expect(button, findsOneWidget);
    // A filled button keeps its own background over the illustration.
    expect(
      find.descendant(of: button, matching: find.byType(FilledButton)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: button, matching: find.byIcon(Icons.language)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: button, matching: find.text('ES')),
      findsOneWidget,
    );
  });

  testWidgets('the light theme shows the daytime illustration', (tester) async {
    await _pump(tester);

    expect(_showsAsset(tester, welcomeLightImage), isTrue);
    expect(_showsAsset(tester, welcomeDarkImage), isFalse);
  });

  testWidgets('the dark theme shows the night illustration', (tester) async {
    await _pump(tester, brightness: Brightness.dark);

    expect(_showsAsset(tester, welcomeDarkImage), isTrue);
    expect(_showsAsset(tester, welcomeLightImage), isFalse);
  });

  testWidgets('a small screen still reaches "Inicio"', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pump(tester);

    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();
    expect(find.text('Pantalla de login'), findsOneWidget);
  });

  testWidgets('a laptop window fills the left with the scene', (tester) async {
    tester.view
      ..physicalSize = const Size(1920, 1080)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester);

    final scene = tester.getRect(find.byType(Image));
    final title = tester.getRect(find.text('Piso en Común'));
    final button = tester.getRect(find.byType(GlowButton));
    // The scene fills the left side, top to bottom, beside the name.
    expect(scene.left, 0);
    expect(scene.top, 0);
    expect(scene.height, 1080);
    expect(scene.width, greaterThanOrEqualTo(1920 / 2));
    expect(scene.right, lessThan(title.left));
    // It fades out towards the centre.
    expect(find.byType(ShaderMask), findsOneWidget);
    expect(button.left, greaterThan(scene.right));
    expect(button.width, lessThanOrEqualTo(400));
  });

  testWidgets('a phone keeps the button across the screen', (tester) async {
    tester.view
      ..physicalSize = const Size(400, 860)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester);

    expect(tester.getRect(find.byType(GlowButton)).width, 400 - 48);
  });

  group('Continuar con Google', () {
    const google = 'Continuar con Google';

    testWidgets('is hidden in builds without a Google client', (tester) async {
      await _pump(tester);

      expect(find.text(google), findsNothing);
      expect(find.text('Inicio'), findsOneWidget);
    });

    testWidgets('signs in with the chosen Google account', (tester) async {
      final auth = FakeAuthRepository();
      await _pump(tester, google: true, auth: auth);

      await tester.tap(find.text(google));
      await tester.pumpAndSettle();

      expect(auth.googleCalls, 1);
      expect(auth.currentStatus, isA<SignedIn>());
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('closing the account picker says nothing', (tester) async {
      final auth = FakeAuthRepository()..googleResult = false;
      await _pump(tester, google: true, auth: auth);

      await tester.tap(find.text(google));
      await tester.pumpAndSettle();

      expect(auth.googleCalls, 1);
      expect(auth.currentStatus, isA<SignedOut>());
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text(google), findsOneWidget);
    });

    testWidgets('a failure explains it and offers the email', (tester) async {
      final auth = FakeAuthRepository()
        ..googleFailures.add(AuthFailure.googleFailed);
      await _pump(tester, google: true, auth: auth);

      await tester.tap(find.text(google));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'No se ha podido entrar con Google. '
          'Vuelve a intentarlo o entra con tu correo.',
        ),
        findsOneWidget,
      );
      expect(find.text('Inicio'), findsOneWidget);
    });
  });
}
