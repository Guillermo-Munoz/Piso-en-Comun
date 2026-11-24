import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:piso_en_comun/app/app.dart';
import 'package:piso_en_comun/app/theme.dart';
import 'package:piso_en_comun/core/widgets/glow.dart';

void main() {
  testWidgets('every go_router screen sits on the glowing backdrop', (
    tester,
  ) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(
        theme: buildTheme(Brightness.dark, AppPalette.values.first),
        builder: glowAppBuilder,
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.ancestor(of: find.text('home'), matching: find.byType(GlowBackdrop)),
      findsWidgets,
    );
  });
}
