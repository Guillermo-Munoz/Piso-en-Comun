import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/auth/presentation/login_screen.dart';

import '../fake_auth_repository.dart';

Future<void> _pumpLogin(WidgetTester tester, FakeAuthRepository repo) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(repo)],
      child: const MaterialApp(home: LoginScreen()),
    ),
  );
}

void main() {
  testWidgets('shows the error next to each empty field and does not submit', (
    tester,
  ) async {
    final repo = FakeAuthRepository();
    await _pumpLogin(tester, repo);

    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pump();

    expect(find.text('Introduce tu correo.'), findsOneWidget);
    expect(find.text('Introduce tu contraseña.'), findsOneWidget);
    expect(repo.signInCalls, 0);
  });

  testWidgets('tapping twice while signing in sends a single request', (
    tester,
  ) async {
    final repo = FakeAuthRepository()..signInCompleter = Completer<void>();
    await _pumpLogin(tester, repo);

    await tester.enterText(find.byKey(const Key('email')), 'paula@test.local');
    await tester.enterText(find.byKey(const Key('password')), 'secret123');
    await tester.tap(find.byKey(const Key('submit')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('submit')), warnIfMissed: false);
    await tester.pump();

    expect(repo.signInCalls, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repo.signInCompleter!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('explains that the session expired when sent back to login', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        ],
        child: const MaterialApp(home: LoginScreen(sessionExpired: true)),
      ),
    );

    expect(
      find.text('Tu sesión ha caducado. Vuelve a iniciar sesión.'),
      findsOneWidget,
    );
  });
}
