import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flat_detail_screen.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';
import 'package:piso_en_comun/features/flats/presentation/my_flats_screen.dart';
import 'package:piso_en_comun/features/invitations/presentation/invitations_providers.dart';

import '../../auth/fake_auth_repository.dart';
import '../../invitations/fake_invitations_repository.dart';
import '../fake_flats_repository.dart';

const _paula = SignedIn(AppUser(id: 'paula', email: 'paula@test.local'));

/// Fails the next [myFlatsFailures] list fetches, like a lost connection.
class _FlakyFlatsRepository extends FakeFlatsRepository {
  _FlakyFlatsRepository({required super.myFlat});

  int myFlatsFailures = 0;

  @override
  Future<List<MyFlat>> fetchMyFlats(String userId) async {
    if (myFlatsFailures > 0) {
      myFlatsFailures--;
      throw StateError('offline');
    }
    return super.fetchMyFlats(userId);
  }
}

Future<void> _pump(
  WidgetTester tester,
  FakeFlatsRepository flats,
  Widget screen,
) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(_paula)),
        flatsRepositoryProvider.overrideWithValue(flats),
        invitationsRepositoryProvider.overrideWithValue(
          FakeInvitationsRepository(),
        ),
      ],
      child: MaterialApp(home: screen),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  testWidgets('Mis pisos retries after a connection error and says so', (
    tester,
  ) async {
    final repo = _FlakyFlatsRepository(
      myFlat: MyFlat(flat: testFlat(), role: FlatRole.owner),
    )..myFlatsFailures = 1;
    await _pump(tester, repo, const MyFlatsScreen());

    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.text('Piso Lavapiés'), findsNothing);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('Piso Lavapiés'), findsOneWidget);
    expect(
      find.text('Conexión recuperada: pisos actualizados.'),
      findsOneWidget,
    );
  });

  testWidgets('the flat home retries after a connection error and says so', (
    tester,
  ) async {
    final repo = FakeFlatsRepository(
      myFlat: MyFlat(flat: testFlat(), role: FlatRole.owner),
    )..failNextFetchFlat = true;
    await _pump(tester, repo, const FlatDetailScreen(flatId: 'flat-1'));

    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.text('Piso Lavapiés'), findsNothing);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('Piso Lavapiés'), findsOneWidget);
    expect(find.text('Conexión recuperada: piso actualizado.'), findsOneWidget);
  });
}
