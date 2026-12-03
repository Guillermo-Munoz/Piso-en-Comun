import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/app/appearance.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/auth/presentation/login_screen.dart';
import 'package:piso_en_comun/features/auth/presentation/remembered_email.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fake_auth_repository.dart';

Future<void> _pumpLogin(
  WidgetTester tester,
  FakeAuthRepository repo, {
  bool google = false,
}) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(repo),
        googleSignInAvailableProvider.overrideWithValue(google),
      ],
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

  group('Recordarme', () {
    Future<SharedPreferences> pumpWithPrefs(
      WidgetTester tester,
      FakeAuthRepository repo,
      Map<String, Object> stored,
    ) async {
      SharedPreferences.setMockInitialValues(stored);
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(repo),
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      return prefs;
    }

    bool checked(WidgetTester tester) => tester
        .widget<CheckboxListTile>(
          find.widgetWithText(CheckboxListTile, 'Recordarme'),
        )
        .value!;

    testWidgets('a remembered email is filled in and the box is ticked', (
      tester,
    ) async {
      await pumpWithPrefs(tester, FakeAuthRepository(), {
        rememberedEmailKey: 'paula@test.local',
      });

      expect(find.text('paula@test.local'), findsOneWidget);
      expect(checked(tester), isTrue);
    });

    testWidgets('signing in with the box ticked remembers the email', (
      tester,
    ) async {
      final prefs = await pumpWithPrefs(tester, FakeAuthRepository(), {});
      expect(checked(tester), isFalse);

      await tester.enterText(
        find.byKey(const Key('email')),
        ' paula@test.local ',
      );
      await tester.enterText(find.byKey(const Key('password')), 'secret123');
      await tester.tap(find.text('Recordarme'));
      await tester.tap(find.byKey(const Key('submit')));
      await tester.pumpAndSettle();

      expect(prefs.getString(rememberedEmailKey), 'paula@test.local');
    });

    testWidgets('signing in with the box unticked forgets the email', (
      tester,
    ) async {
      final prefs = await pumpWithPrefs(tester, FakeAuthRepository(), {
        rememberedEmailKey: 'paula@test.local',
      });

      await tester.enterText(find.byKey(const Key('password')), 'secret123');
      await tester.tap(find.text('Recordarme'));
      await tester.tap(find.byKey(const Key('submit')));
      await tester.pumpAndSettle();

      expect(prefs.getString(rememberedEmailKey), isNull);
    });

    testWidgets('the password is never stored by the app', (tester) async {
      final prefs = await pumpWithPrefs(tester, FakeAuthRepository(), {});

      await tester.enterText(
        find.byKey(const Key('email')),
        'paula@test.local',
      );
      await tester.enterText(find.byKey(const Key('password')), 'secret123');
      await tester.tap(find.text('Recordarme'));
      await tester.tap(find.byKey(const Key('submit')));
      await tester.pumpAndSettle();

      for (final key in prefs.getKeys()) {
        expect(prefs.get(key).toString(), isNot(contains('secret123')));
      }
    });
  });

  testWidgets('the login password can be shown', (tester) async {
    await _pumpLogin(tester, FakeAuthRepository());

    expect(find.byTooltip('Mostrar contraseña'), findsOneWidget);
  });

  testWidgets('the login also offers Google, which signs in', (tester) async {
    final repo = FakeAuthRepository();
    await _pumpLogin(tester, repo, google: true);

    await tester.ensureVisible(find.text('Continuar con Google'));
    await tester.tap(find.text('Continuar con Google'));
    await tester.pumpAndSettle();

    expect(repo.googleCalls, 1);
    expect(repo.signInCalls, 0);
  });

  testWidgets('without a Google client the login has no Google button', (
    tester,
  ) async {
    await _pumpLogin(tester, FakeAuthRepository());

    expect(find.text('Continuar con Google'), findsNothing);
  });
}
