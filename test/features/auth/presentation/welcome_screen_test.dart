import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:piso_en_comun/features/auth/presentation/welcome_screen.dart';

Future<void> _pump(WidgetTester tester, {Brightness? brightness}) async {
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
    MaterialApp.router(
      theme: ThemeData(brightness: brightness ?? Brightness.light),
      routerConfig: router,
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
}
