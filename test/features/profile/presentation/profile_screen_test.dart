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
}
