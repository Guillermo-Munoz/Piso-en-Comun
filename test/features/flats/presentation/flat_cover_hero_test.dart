import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/core/photos/remote_photo.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flat_detail_screen.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';
import 'package:piso_en_comun/features/flats/presentation/my_flats_screen.dart';

import '../../auth/fake_auth_repository.dart';
import '../fake_flats_repository.dart';

const _paula = SignedIn(AppUser(id: 'paula', email: 'paula@test.local'));

/// "Mis pisos" with [flat]; its home opens over it.
///
/// A photo only flies while the route it lands on animates. go_router gives
/// a `builder` route a page without a transition here (it looks for
/// material_ui's MaterialApp), so these routes ask for a MaterialPage.
Future<GoRouter> _pumpMyFlats(
  WidgetTester tester,
  Flat flat, {
  bool disableAnimations = false,
}) async {
  final router = GoRouter(
    initialLocation: '/flats',
    routes: [
      GoRoute(
        path: '/flats',
        pageBuilder: (_, state) =>
            MaterialPage(key: state.pageKey, child: const MyFlatsScreen()),
        routes: [
          GoRoute(
            path: ':flatId',
            pageBuilder: (_, state) => MaterialPage(
              key: state.pageKey,
              child: FlatDetailScreen(flatId: state.pathParameters['flatId']!),
            ),
          ),
        ],
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(_paula)),
        flatsRepositoryProvider.overrideWithValue(
          FakeFlatsRepository(
            myFlat: MyFlat(flat: flat, role: FlatRole.owner),
          ),
        ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: disableAnimations),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

/// Loads the flat's home ahead, as after a first visit: a home still
/// loading has no photo to receive the flight.
Future<void> _loadFlatHome(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MyFlatsScreen)))
        .read(flatProvider('flat-1').future);

/// Opens the flat's home from its card and stops at the start of the
/// transition: go_router applies the push, the home is laid out and
/// measured, then any flight takes off. Frames of no duration keep the
/// transition at its start.
Future<void> _openFromCard(WidgetTester tester) async {
  await tester.tap(find.byType(RemotePhoto));
  for (var frame = 0; frame < 3; frame++) {
    await tester.pump();
  }
}

List<Object> _heroTags(WidgetTester tester) => [
  for (final hero in tester.widgetList<Hero>(find.byType(Hero))) hero.tag,
];

/// Opacities laid over the cover photo on screen.
Iterable<double> _photoOpacities(WidgetTester tester) => tester
    .widgetList<Opacity>(
      find.ancestor(
        of: find.byType(RemotePhoto),
        matching: find.byType(Opacity),
      ),
    )
    .map((opacity) => opacity.opacity);

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  testWidgets('the card and the flat home carry the cover under one tag', (
    tester,
  ) async {
    final router = await _pumpMyFlats(
      tester,
      testFlat(coverPath: 'flat-1/cover-1'),
    );
    expect(_heroTags(tester), ['flat-cover-flat-1']);

    router.push('/flats/flat-1');
    await tester.pumpAndSettle();

    expect(find.byType(FlatDetailScreen), findsOneWidget);
    expect(_heroTags(tester), ['flat-cover-flat-1']);
  });

  testWidgets('a flat without a cover has no hero', (tester) async {
    final router = await _pumpMyFlats(tester, testFlat());
    expect(find.byType(Hero), findsNothing);

    router.push('/flats/flat-1');
    await tester.pumpAndSettle();

    expect(find.byType(FlatDetailScreen), findsOneWidget);
    expect(find.byType(Hero), findsNothing);
  });

  testWidgets(
    "an archived flat's photo flies from its dimmed card to full strength",
    (tester) async {
      await _pumpMyFlats(
        tester,
        testFlat(archived: true, coverPath: 'flat-1/cover-1'),
      );
      await tester.tap(find.text('Archivados (1)'));
      await tester.pumpAndSettle();
      expect(_photoOpacities(tester), [0.45]);
      await _loadFlatHome(tester);

      await _openFromCard(tester);

      // In flight: one photo on screen, taking off as dim as the card's.
      expect(find.byType(RemotePhoto), findsOneWidget);
      final flight = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.byType(RemotePhoto),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(flight.opacity.value, 0.45);

      await tester.pumpAndSettle();
      expect(find.byType(FlatDetailScreen), findsOneWidget);
      expect(_photoOpacities(tester), everyElement(1.0));
    },
  );

  testWidgets('with animations removed the photo does not fly', (tester) async {
    await _pumpMyFlats(
      tester,
      testFlat(coverPath: 'flat-1/cover-1'),
      disableAnimations: true,
    );
    await _loadFlatHome(tester);

    await _openFromCard(tester);

    // Both screens keep their own photo while they cross-fade.
    expect(find.byType(RemotePhoto), findsNWidgets(2));

    await tester.pumpAndSettle();
    expect(find.byType(FlatDetailScreen), findsOneWidget);
  });
}
