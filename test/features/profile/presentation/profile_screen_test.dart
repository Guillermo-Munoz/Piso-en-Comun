import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/auth/domain/auth_failure.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/profile/presentation/profile_providers.dart';
import 'package:piso_en_comun/features/profile/presentation/profile_screen.dart';

import '../../auth/fake_auth_repository.dart';
import '../fake_profile_repository.dart';

const _paula = SignedIn(AppUser(id: 'paula', email: 'paula@test.local'));

Future<FakeAuthRepository> _pump(WidgetTester tester) async {
  final auth = FakeAuthRepository(_paula);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
      ],
      child: const MaterialApp(home: ProfileScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return auth;
}

void main() {
  testWidgets('saving the name keeps the form on screen', (tester) async {
    await _pump(tester);

    await tester.enterText(find.byType(TextFormField), 'Paula G.');
    await tester.tap(find.text('Guardar nombre'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.byType(TextFormField), findsOneWidget);
    }
    await tester.pumpAndSettle();

    expect(find.text('Nombre guardado.'), findsOneWidget);
    expect(find.text('Paula G.'), findsOneWidget);
  });

  testWidgets('a failed sign out tells the user instead of failing silently', (
    tester,
  ) async {
    final auth = await _pump(tester);
    auth.signOutFailures.add(AuthFailure.network);

    await tester.ensureVisible(find.text('Cerrar sesión'));
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(
      find.text('No hay conexión. Comprueba tu red y vuelve a intentarlo.'),
      findsOneWidget,
    );
  });

  group('delete account', () {
    Future<void> openConfirmation(WidgetTester tester) async {
      await tester.ensureVisible(find.text('Eliminar cuenta'));
      await tester.tap(find.text('Eliminar cuenta'));
      await tester.pumpAndSettle();
    }

    testWidgets('explains the consequences, deletes and signs out', (
      tester,
    ) async {
      final auth = await _pump(tester);

      await openConfirmation(tester);
      expect(find.text('¿Eliminar tu cuenta?'), findsOneWidget);
      expect(find.textContaining('no se puede deshacer'), findsOneWidget);
      expect(find.textContaining('Cuenta eliminada'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
      // Signed out, the screen shows a spinner until the router (absent
      // here) leaves it, so it never settles.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(auth.deleteAccountCalls, 1);
      expect(auth.currentStatus, isA<SignedOut>());
    });

    testWidgets('cancelling keeps the account', (tester) async {
      final auth = await _pump(tester);

      await openConfirmation(tester);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(auth.deleteAccountCalls, 0);
      expect(auth.currentStatus, _paula);
    });

    testWidgets('a failed deletion tells the user and keeps the account', (
      tester,
    ) async {
      final auth = await _pump(tester);
      auth.deleteAccountFailures.add(AuthFailure.network);

      await openConfirmation(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
      await tester.pumpAndSettle();

      expect(
        find.text('No hay conexión. Comprueba tu red y vuelve a intentarlo.'),
        findsOneWidget,
      );
      expect(auth.currentStatus, _paula);
    });
  });
}
