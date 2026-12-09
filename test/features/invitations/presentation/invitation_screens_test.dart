import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';
import 'package:piso_en_comun/features/flats/presentation/members_screen.dart';
import 'package:piso_en_comun/features/invitations/domain/invitation.dart';
import 'package:piso_en_comun/features/invitations/presentation/invitations_providers.dart';
import 'package:piso_en_comun/features/invitations/presentation/invite_screen.dart';
import 'package:piso_en_comun/features/invitations/presentation/join_flat_screen.dart';
import 'package:piso_en_comun/features/invitations/presentation/qr_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/fake_auth_repository.dart';
import '../../flats/fake_flats_repository.dart';
import '../fake_invitations_repository.dart';

const _paula = SignedIn(AppUser(id: 'paula', email: 'paula@test.local'));

final _members = [
  FlatMember(
    userId: 'paula',
    displayName: 'Paula',
    role: FlatRole.owner,
    joinedAt: DateTime(2026, 9, 1),
  ),
  FlatMember(
    userId: 'ana',
    displayName: 'Ana',
    role: FlatRole.editor,
    joinedAt: DateTime(2026, 9, 2),
  ),
];

Future<void> _pump(
  WidgetTester tester, {
  required String location,
  required FakeInvitationsRepository invitations,
  FlatRole myRole = FlatRole.owner,
  bool qrScanAvailable = true,
  String scannedQr = 'pisoencomun:invite:ABCDE23456',
}) {
  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(path: '/join', builder: (_, _) => const JoinFlatScreen()),
      GoRoute(
        path: '/flats/:flatId',
        builder: (_, state) =>
            Scaffold(body: Text('Piso ${state.pathParameters['flatId']}')),
        routes: [
          GoRoute(
            path: 'members',
            builder: (_, _) => const MembersScreen(flatId: 'flat-1'),
          ),
          GoRoute(
            path: 'invite',
            builder: (_, _) => const InviteScreen(flatId: 'flat-1'),
          ),
        ],
      ),
    ],
  );
  return tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(_paula)),
        flatsRepositoryProvider.overrideWithValue(
          FakeFlatsRepository(
            myFlat: MyFlat(flat: testFlat(), role: myRole),
            members: _members,
          ),
        ),
        invitationsRepositoryProvider.overrideWithValue(invitations),
        qrScanAvailableProvider.overrideWithValue(qrScanAvailable),
        // Stands in for the camera: a button that "scans" [scannedQr].
        qrScannerBuilderProvider.overrideWithValue(
          (onScanned) => TextButton(
            onPressed: () => onScanned(scannedQr),
            child: const Text('Simular escaneo'),
          ),
        ),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
}

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  group('Unirme con código', () {
    testWidgets('opens the flat after joining', (tester) async {
      await _pump(
        tester,
        location: '/join',
        invitations: FakeInvitationsRepository(),
      );

      await tester.enterText(find.byType(TextFormField), 'abcde-23456');
      await tester.tap(find.text('Unirme'));
      await tester.pumpAndSettle();

      expect(find.text('Piso flat-1'), findsOneWidget);
      expect(find.text('Te has unido al piso.'), findsOneWidget);
    });

    testWidgets('explains that the invitation is for another account', (
      tester,
    ) async {
      final repo = FakeInvitationsRepository()
        ..acceptError = const PostgrestException(
          message: 'invitation_wrong_account',
          code: 'P0001',
        );
      await _pump(tester, location: '/join', invitations: repo);

      await tester.enterText(find.byType(TextFormField), 'ABCDE-23456');
      await tester.tap(find.text('Unirme'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Esta invitación es para otra cuenta. Inicia sesión con el correo '
          'al que se envió.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('validates the code next to the field', (tester) async {
      final repo = FakeInvitationsRepository();
      await _pump(tester, location: '/join', invitations: repo);

      await tester.enterText(find.byType(TextFormField), 'ABC');
      await tester.tap(find.text('Unirme'));
      await tester.pump();

      expect(
        find.text('El código tiene 10 letras y números, como ABCDE-23456.'),
        findsOneWidget,
      );
    });
  });

  group('Unirme con QR', () {
    testWidgets('scanning the invitation QR joins the flat', (tester) async {
      final repo = FakeInvitationsRepository();
      await _pump(tester, location: '/join', invitations: repo);

      await tester.tap(find.text('QR'));
      await tester.pumpAndSettle();
      expect(find.textContaining('El QR caduca al minuto'), findsOneWidget);
      await tester.tap(find.text('Simular escaneo'));
      await tester.pumpAndSettle();

      expect(repo.acceptedCodes, ['ABCDE23456']);
      expect(find.text('Piso flat-1'), findsOneWidget);
      expect(find.text('Te has unido al piso.'), findsOneWidget);
    });

    testWidgets('another QR is not taken as an invitation', (tester) async {
      final repo = FakeInvitationsRepository();
      await _pump(
        tester,
        location: '/join',
        invitations: repo,
        scannedQr: 'https://example.com',
      );

      await tester.tap(find.text('QR'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simular escaneo'));
      await tester.pumpAndSettle();

      expect(repo.acceptedCodes, isEmpty);
      expect(
        find.text('Este QR no es una invitación de Piso en Común.'),
        findsOneWidget,
      );
    });

    testWidgets('a failed join from a QR shows why', (tester) async {
      final repo = FakeInvitationsRepository()
        ..acceptError = const PostgrestException(
          message: 'invitation_wrong_account',
          code: 'P0001',
        );
      await _pump(tester, location: '/join', invitations: repo);

      await tester.tap(find.text('QR'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simular escaneo'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Esta invitación es para otra cuenta. Inicia sesión con el correo '
          'al que se envió.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('without a camera scanner only the code is offered', (
      tester,
    ) async {
      await _pump(
        tester,
        location: '/join',
        invitations: FakeInvitationsRepository(),
        qrScanAvailable: false,
      );

      expect(find.text('QR'), findsNothing);
      expect(find.byType(TextFormField), findsOneWidget);
    });
  });

  group('Invitar por QR', () {
    testWidgets('generates a QR without asking for an email', (tester) async {
      final repo = FakeInvitationsRepository();
      await _pump(tester, location: '/flats/flat-1/invite', invitations: repo);

      await tester.tap(find.text('QR'));
      await tester.pumpAndSettle();
      expect(find.byType(TextFormField), findsNothing);

      await tester.tap(find.text('Lector'));
      await tester.tap(find.text('Generar QR'));
      await tester.pumpAndSettle();

      expect(repo.qrCreations, [('flat-1', FlatRole.reader)]);
      expect(repo.createCalls, 0);
      expect(repo.sentEmails, isEmpty);
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('Caduca en 1:00'), findsOneWidget);
    });

    testWidgets('counts down and offers another QR at zero', (tester) async {
      final repo = FakeInvitationsRepository();
      await _pump(tester, location: '/flats/flat-1/invite', invitations: repo);

      await tester.tap(find.text('QR'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Generar QR'));
      await tester.pumpAndSettle();

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Caduca en 0:59'), findsOneWidget);
      expect(find.text('Generar otro QR'), findsNothing);

      await tester.pump(const Duration(seconds: 59));
      expect(find.byType(QrImageView), findsNothing);
      expect(find.text('El QR ha caducado.'), findsOneWidget);

      await tester.tap(find.text('Generar otro QR'));
      await tester.pumpAndSettle();
      expect(repo.qrCreations, hasLength(2));
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('Caduca en 1:00'), findsOneWidget);
    });

    testWidgets('when someone uses the QR the owner goes back to the flat', (
      tester,
    ) async {
      final repo = FakeInvitationsRepository();
      await _pump(tester, location: '/flats/flat-1/invite', invitations: repo);

      await tester.tap(find.text('QR'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Generar QR'));
      await tester.pumpAndSettle();

      // Nobody has scanned it yet: the QR stays.
      await tester.pump(const Duration(seconds: 2));
      expect(find.byType(QrImageView), findsOneWidget);

      repo.invitations.add(
        Invitation(
          id: 'qr1',
          email: null,
          role: FlatRole.editor,
          createdAt: DateTime.now(),
          expiresAt: DateTime.now().add(qrInvitationLifetime),
          usedAt: DateTime.now(),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.text('Piso flat-1'), findsOneWidget);
      expect(
        find.text('Alguien se ha unido al piso con el QR.'),
        findsOneWidget,
      );
    });

    testWidgets('an email invitation shows only its code', (tester) async {
      final repo = FakeInvitationsRepository();
      await _pump(tester, location: '/flats/flat-1/invite', invitations: repo);

      await tester.enterText(find.byType(TextFormField), 'ana@test.local');
      await tester.tap(find.text('Crear invitación'));
      await tester.pumpAndSettle();

      expect(find.text('ABCDE-23456'), findsOneWidget);
      expect(find.text('QR'), findsNothing);
      expect(find.byType(QrImageView), findsNothing);
    });
  });

  testWidgets('inviting shows the code once to share it', (tester) async {
    final repo = FakeInvitationsRepository();
    await _pump(tester, location: '/flats/flat-1/invite', invitations: repo);

    await tester.enterText(find.byType(TextFormField), 'ana@test.local');
    await tester.tap(find.text('Lector'));
    await tester.tap(find.text('Crear invitación'));
    await tester.pumpAndSettle();

    expect(repo.createCalls, 1);
    expect(find.text('ABCDE-23456'), findsOneWidget);
    expect(find.textContaining('ana@test.local'), findsWidgets);
  });

  testWidgets('the code is also emailed to the invited address', (
    tester,
  ) async {
    final repo = FakeInvitationsRepository();
    await _pump(tester, location: '/flats/flat-1/invite', invitations: repo);

    await tester.enterText(find.byType(TextFormField), ' Ana@Test.local ');
    await tester.tap(find.text('Crear invitación'));
    await tester.pumpAndSettle();

    expect(repo.sentEmails, [('i1', 'ABCDE-23456')]);
    expect(
      find.text('Te hemos enviado el código a ana@test.local.'),
      findsOneWidget,
    );
    expect(find.text('ABCDE-23456'), findsOneWidget);
  });

  testWidgets('a failed email keeps the invitation and its code', (
    tester,
  ) async {
    final repo = FakeInvitationsRepository()
      ..sendEmailError = Exception('email_not_configured');
    await _pump(tester, location: '/flats/flat-1/invite', invitations: repo);

    await tester.enterText(find.byType(TextFormField), 'ana@test.local');
    await tester.tap(find.text('Crear invitación'));
    await tester.pumpAndSettle();

    expect(repo.createCalls, 1);
    expect(
      find.text('No se pudo enviar el correo: comparte el código a mano.'),
      findsOneWidget,
    );
    expect(find.text('ABCDE-23456'), findsOneWidget);
    expect(find.text('Invitación creada'), findsOneWidget);
  });

  testWidgets('a second tap while creating makes a single invitation', (
    tester,
  ) async {
    final gate = Completer<void>();
    final repo = FakeInvitationsRepository()..createGate = gate;
    await _pump(tester, location: '/flats/flat-1/invite', invitations: repo);

    await tester.enterText(find.byType(TextFormField), 'ana@test.local');
    // Both taps land before the creation finishes.
    await tester.tap(find.text('Crear invitación'));
    await tester.tap(find.text('Crear invitación'), warnIfMissed: false);
    gate.complete();
    await tester.pumpAndSettle();

    expect(repo.createCalls, 1);
    expect(repo.sentEmails, hasLength(1));
  });

  group('Miembros', () {
    testWidgets('the owner can invite and change other roles', (tester) async {
      final repo = FakeInvitationsRepository();
      await _pump(tester, location: '/flats/flat-1/members', invitations: repo);
      await tester.pumpAndSettle();

      expect(find.text('Invitar'), findsOneWidget);
      await tester.tap(find.byTooltip('Cambiar rol de Ana'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hacer lector'));
      await tester.pumpAndSettle();

      expect(repo.roleChanges, [('ana', FlatRole.reader)]);
    });

    testWidgets('a QR invitation is listed without an email', (tester) async {
      final repo = FakeInvitationsRepository()
        ..invitations.add(
          Invitation(
            id: 'qr-1',
            email: null,
            role: FlatRole.reader,
            createdAt: DateTime(2026, 12, 9),
            expiresAt: DateTime(2026, 12, 9, 0, 1),
          ),
        );
      await _pump(tester, location: '/flats/flat-1/members', invitations: repo);
      await tester.pumpAndSettle();

      expect(find.text('Invitación por QR'), findsOneWidget);
    });

    testWidgets('an editor only sees the member list', (tester) async {
      await _pump(
        tester,
        location: '/flats/flat-1/members',
        invitations: FakeInvitationsRepository(),
        myRole: FlatRole.editor,
      );
      await tester.pumpAndSettle();

      expect(find.text('Invitar'), findsNothing);
      expect(find.byTooltip('Cambiar rol de Ana'), findsNothing);
      expect(find.text('Invitaciones'), findsNothing);
    });
  });
}
