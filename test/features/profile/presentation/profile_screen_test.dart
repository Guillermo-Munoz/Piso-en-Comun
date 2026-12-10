import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/core/photos/photo_picker.dart';
import 'package:piso_en_comun/core/photos/remote_photo.dart';
import 'package:piso_en_comun/features/auth/domain/auth_failure.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/documents/presentation/documents_providers.dart';
import 'package:piso_en_comun/features/profile/domain/profile.dart';
import 'package:piso_en_comun/features/profile/presentation/member_avatar.dart';
import 'package:piso_en_comun/features/profile/presentation/profile_providers.dart';
import 'package:piso_en_comun/features/profile/presentation/profile_screen.dart';
import 'package:piso_en_comun/features/subscription/domain/subscription.dart';
import 'package:piso_en_comun/features/subscription/presentation/subscription_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../../core/fake_photo_picker.dart';
import '../../auth/fake_auth_repository.dart';
import '../../subscription/fake_subscription_repository.dart';
import '../fake_profile_repository.dart';

const _paula = SignedIn(AppUser(id: 'paula', email: 'paula@test.local'));

Future<FakeAuthRepository> _pump(
  WidgetTester tester, {
  FakeProfileRepository? profiles,
  FakePhotoPicker? picker,
  FakeSubscriptionRepository? subscriptions,
  RecordingUrlOpener? opener,
}) async {
  final auth = FakeAuthRepository(_paula);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(
          profiles ?? FakeProfileRepository(),
        ),
        avatarPhotoPickerProvider.overrideWithValue(
          picker ?? FakePhotoPicker(),
        ),
        subscriptionRepositoryProvider.overrideWithValue(
          subscriptions ?? FakeSubscriptionRepository(),
        ),
        urlOpenerProvider.overrideWithValue(opener ?? RecordingUrlOpener()),
      ],
      child: const MaterialApp(home: ProfileScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return auth;
}

Future<void> _chooseFromGallery(WidgetTester tester) async {
  await tester.tap(find.text('Cambiar foto'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Elegir de la galería'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  testWidgets('the profile offers the language with the current one', (
    tester,
  ) async {
    await _pump(tester);

    final tile = find.widgetWithText(ListTile, 'Idioma');
    expect(tile, findsOneWidget);
    expect(
      find.descendant(of: tile, matching: find.byIcon(Icons.language)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tile, matching: find.text('Español')),
      findsOneWidget,
    );
  });

  testWidgets('the profile shows what the extras include and what is coming', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Qué incluyen los Extras'), findsOneWidget);
    expect(find.text('Próximamente'), findsOneWidget);
  });

  group('profile photo', () {
    testWidgets('without a photo the disc shows the initial and only the '
        'change action', (tester) async {
      await _pump(tester);

      expect(find.byType(MemberAvatar), findsOneWidget);
      expect(find.text('P'), findsOneWidget);
      expect(find.text('Cambiar foto'), findsOneWidget);
      expect(find.text('Quitar foto'), findsNothing);
    });

    testWidgets('a photo from the gallery is uploaded '
        'and shown', (tester) async {
      final profiles = FakeProfileRepository();
      final picker = FakePhotoPicker(testPhoto());
      await _pump(tester, profiles: profiles, picker: picker);

      await _chooseFromGallery(tester);

      expect(picker.sources, [PhotoSource.gallery]);
      expect(profiles.uploaded, hasLength(1));
      expect(find.text('Foto cambiada.'), findsOneWidget);
      expect(find.byType(RemotePhoto), findsOneWidget);
      expect(find.text('Quitar foto'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('cancelling the picker uploads nothing', (tester) async {
      final profiles = FakeProfileRepository();
      await _pump(tester, profiles: profiles, picker: FakePhotoPicker());

      await _chooseFromGallery(tester);

      expect(profiles.uploaded, isEmpty);
      expect(find.text('Foto cambiada.'), findsNothing);
    });

    testWidgets('a failed upload explains it and keeps the initial', (
      tester,
    ) async {
      final profiles = FakeProfileRepository()
        ..setPhotoError = const PostgrestException(
          message: 'invalid_photo_path',
          code: '22023',
        );
      await _pump(
        tester,
        profiles: profiles,
        picker: FakePhotoPicker(testPhoto()),
      );

      await _chooseFromGallery(tester);

      expect(
        find.text('La foto no se ha subido bien. Vuelve a intentarlo.'),
        findsOneWidget,
      );
      expect(find.text('P'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text('Quitar foto'), findsNothing);
    });

    testWidgets('removing the photo brings the initial back', (tester) async {
      final profiles = FakeProfileRepository();
      profiles.profiles['paula'] = const Profile(
        id: 'paula',
        displayName: 'Paula',
        avatarPath: 'paula/photo-1',
      );
      await _pump(tester, profiles: profiles);
      expect(find.byType(RemotePhoto), findsOneWidget);

      await tester.tap(find.text('Quitar foto'));
      await tester.pumpAndSettle();

      expect(profiles.removePhotoCalls, 1);
      expect(find.text('Foto quitada.'), findsOneWidget);
      expect(find.text('P'), findsOneWidget);
      expect(find.text('Quitar foto'), findsNothing);

      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('the profile leads to the user\'s invoices', (tester) async {
    await _pump(tester);

    expect(find.text('Mis facturas', skipOffstage: false), findsOneWidget);
  });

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

  group('extras', () {
    testWidgets('without a subscription the extras row starts the trial', (
      tester,
    ) async {
      final subscriptions = FakeSubscriptionRepository();
      final opener = RecordingUrlOpener();
      await _pump(tester, subscriptions: subscriptions, opener: opener);

      expect(find.text('Extras'), findsOneWidget);
      expect(find.text('Sin suscripción'), findsOneWidget);
      expect(find.text('Gestionar'), findsNothing);

      await tester.ensureVisible(find.text('Probar gratis'));
      await tester.tap(find.text('Probar gratis'));
      await tester.pumpAndSettle();

      expect(subscriptions.checkoutCalls, 1);
      expect(subscriptions.portalCalls, 0);
      expect(opener.opened, [FakeSubscriptionRepository.checkout]);
    });

    testWidgets('a subscriber sees the trial end and opens the portal', (
      tester,
    ) async {
      final subscriptions = FakeSubscriptionRepository(
        Subscription(
          hasAccess: true,
          status: SubscriptionStatus.trialing,
          trialEnd: DateTime(2026, 12, 26),
        ),
      );
      final opener = RecordingUrlOpener();
      await _pump(tester, subscriptions: subscriptions, opener: opener);

      expect(find.text('Prueba gratis hasta el 26 dic 2026'), findsOneWidget);
      await tester.ensureVisible(find.text('Gestionar'));
      await tester.tap(find.text('Gestionar'));
      await tester.pumpAndSettle();

      expect(subscriptions.portalCalls, 1);
      expect(opener.opened, [FakeSubscriptionRepository.portal]);
    });

    testWidgets('the profile works when the subscription cannot be read', (
      tester,
    ) async {
      await _pump(
        tester,
        subscriptions: FakeSubscriptionRepository()
          ..fetchError = StateError('offline'),
      );

      expect(find.text('Extras'), findsNothing);
      expect(find.text('Cambiar foto'), findsOneWidget);
      expect(find.text('Guardar nombre'), findsOneWidget);
      expect(find.text('Cerrar sesión'), findsOneWidget);
    });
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
