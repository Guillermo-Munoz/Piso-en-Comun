import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:piso_en_comun/features/auth/presentation/welcome_screen.dart';

void main() {
  testWidgets('"Inicio" opens the login screen', (tester) async {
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
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('Piso en Común'), findsOneWidget);
    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();

    expect(find.text('Pantalla de login'), findsOneWidget);
  });
}
