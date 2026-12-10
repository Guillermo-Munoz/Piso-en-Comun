import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/admin/presentation/admin_providers.dart';
import 'package:piso_en_comun/features/admin/presentation/admin_screen.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../auth/fake_auth_repository.dart';
import '../fake_admin_repository.dart';

Future<FakeAdminRepository> _pump(
  WidgetTester tester, {
  bool admin = true,
}) async {
  final repo = FakeAdminRepository(
    admin: admin,
    users: [adminUser, anaUser],
    flats: [malasana],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(
          FakeAuthRepository(
            const SignedIn(AppUser(id: 'admin', email: 'admin@test.local')),
          ),
        ),
        adminRepositoryProvider.overrideWithValue(repo),
      ],
      child: const MaterialApp(home: AdminScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

Future<void> _openTab(WidgetTester tester, String tab) async {
  await tester.tap(find.widgetWithText(Tab, tab));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'someone who is not the admin is told the section is not theirs',
    (tester) async {
      await _pump(tester, admin: false);

      expect(
        find.text('Esta sección es solo para la administración de la app.'),
        findsOneWidget,
      );
      expect(find.widgetWithText(Tab, 'Usuarios'), findsNothing);
    },
  );

  testWidgets('the overview counts users, flats and expenses', (tester) async {
    await _pump(tester);

    Finder stat(String label, String value) => find.descendant(
      of: find.byKey(ValueKey('stat-$label')),
      matching: find.text(value),
    );
    expect(stat('Usuarios', '2'), findsOneWidget);
    expect(stat('Bloqueados', '0'), findsOneWidget);
    expect(stat('Pisos', '1'), findsOneWidget);
    expect(stat('Archivados', '0'), findsOneWidget);
    expect(stat('Gastos', '42'), findsOneWidget);
  });

  testWidgets('the admin blocks a user after confirming, then unblocks them', (
    tester,
  ) async {
    final repo = await _pump(tester);
    await _openTab(tester, 'Usuarios');

    expect(find.text('ana@test.local · 2 pisos'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Bloquear'));
    await tester.pumpAndSettle();
    expect(find.text('¿Bloquear a Ana?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Bloquear'));
    await tester.pumpAndSettle();

    expect(repo.user('ana').isBlocked, isTrue);
    expect(find.text('Bloqueado'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Desbloquear'));
    await tester.pumpAndSettle();
    expect(repo.user('ana').isBlocked, isFalse);
    expect(find.text('Bloqueado'), findsNothing);
  });

  testWidgets('cancelling the confirmation leaves the user as they were', (
    tester,
  ) async {
    final repo = await _pump(tester);
    await _openTab(tester, 'Usuarios');

    await tester.tap(find.widgetWithText(TextButton, 'Bloquear'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(repo.user('ana').isBlocked, isFalse);
  });

  testWidgets('the admin account cannot be blocked from the list', (
    tester,
  ) async {
    await _pump(tester);
    await _openTab(tester, 'Usuarios');

    final adminTile = find.ancestor(
      of: find.text('Dueño de la app'),
      matching: find.byType(ListTile),
    );
    expect(
      find.descendant(of: adminTile, matching: find.text('Bloquear')),
      findsNothing,
    );
    expect(
      find.descendant(of: adminTile, matching: find.text('Admin')),
      findsOneWidget,
    );
  });

  testWidgets('the admin archives and reopens a flat', (tester) async {
    final repo = await _pump(tester);
    await _openTab(tester, 'Pisos');

    expect(find.text('Dueño: Paula · 6 miembros'), findsOneWidget);
    await tester.tap(find.byTooltip('Acciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archivar'));
    await tester.pumpAndSettle();
    expect(repo.flat('malasana')!.isArchived, isTrue);
    expect(find.text('Archivado'), findsOneWidget);

    await tester.tap(find.byTooltip('Acciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reabrir'));
    await tester.pumpAndSettle();
    expect(repo.flat('malasana')!.isArchived, isFalse);
  });

  testWidgets('the admin deletes a flat after confirming', (tester) async {
    final repo = await _pump(tester);
    await _openTab(tester, 'Pisos');

    await tester.tap(find.byTooltip('Acciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Eliminar «Piso Malasaña»?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    await tester.pumpAndSettle();

    expect(repo.flat('malasana'), isNull);
    expect(find.text('Piso Malasaña'), findsNothing);
  });

  testWidgets('a refused action explains why', (tester) async {
    final repo = await _pump(tester);
    repo.actionError = const PostgrestException(message: 'cannot_block_admin');
    await _openTab(tester, 'Usuarios');

    await tester.tap(find.widgetWithText(TextButton, 'Bloquear'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Bloquear'));
    await tester.pumpAndSettle();

    expect(
      find.text('No se puede bloquear a otra cuenta de administración.'),
      findsOneWidget,
    );
  });
}
