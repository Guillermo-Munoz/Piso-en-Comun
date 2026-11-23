import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:piso_en_comun/features/auth/domain/auth_failure.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/auth/presentation/forgot_password_screen.dart';

import '../fake_auth_repository.dart';

Future<void> _pump(WidgetTester tester, FakeAuthRepository repo) {
  final router = GoRouter(
    initialLocation: '/forgot-password',
    routes: [
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/flats',
        builder: (_, _) => const Scaffold(body: Text('Mis pisos')),
      ),
    ],
  );
  return tester.pumpWidget(
    ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
}

Future<void> _requestCodeAndFillNewPassword(WidgetTester tester) async {
  await tester.enterText(find.byType(TextFormField), 'paula@test.local');
  await tester.tap(find.text('Enviar código'));
  await tester.pumpAndSettle();
  expect(
    find.text('Hemos enviado un código a paula@test.local.'),
    findsOneWidget,
  );

  await tester.enterText(
    find.widgetWithText(TextFormField, 'Código del correo'),
    '123456',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Contraseña nueva'),
    'nueva-clave-1',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Repite la contraseña'),
    'nueva-clave-1',
  );
}

Future<void> _tapChangePassword(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Cambiar contraseña'));
  await tester.tap(find.text('Cambiar contraseña'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sends the code, saves the new password and opens Mis pisos', (
    tester,
  ) async {
    final repo = FakeAuthRepository();
    await _pump(tester, repo);

    await _requestCodeAndFillNewPassword(tester);
    await _tapChangePassword(tester);

    expect(repo.verifyRecoveryCodeCalls, 1);
    expect(repo.updatePasswordCalls, 1);
    expect(find.text('Mis pisos'), findsOneWidget);
  });

  testWidgets('a rejected password can be retried without reusing the code', (
    tester,
  ) async {
    final repo = FakeAuthRepository()
      ..updatePasswordFailures.add(AuthFailure.samePassword);
    await _pump(tester, repo);

    await _requestCodeAndFillNewPassword(tester);
    await _tapChangePassword(tester);
    expect(
      find.text('La nueva contraseña debe ser distinta de la anterior.'),
      findsOneWidget,
    );

    await _tapChangePassword(tester);

    expect(repo.verifyRecoveryCodeCalls, 1);
    expect(repo.updatePasswordCalls, 2);
    expect(find.text('Mis pisos'), findsOneWidget);
  });
}
