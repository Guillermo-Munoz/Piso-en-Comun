import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/core/widgets/glow.dart';
import 'package:piso_en_comun/features/agenda/presentation/agenda_providers.dart';
import 'package:piso_en_comun/app/theme.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flat_cover.dart';
import 'package:piso_en_comun/features/flats/presentation/flat_detail_screen.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';
import 'package:piso_en_comun/features/flats/presentation/members_screen.dart';
import 'package:piso_en_comun/features/flats/presentation/my_flats_screen.dart';
import 'package:piso_en_comun/features/invitations/presentation/invitations_providers.dart';
import 'package:piso_en_comun/features/issues/domain/issue.dart';
import 'package:piso_en_comun/features/issues/presentation/issues_providers.dart';
import 'package:piso_en_comun/core/photos/remote_photo.dart';
import 'package:piso_en_comun/features/profile/presentation/profile_providers.dart';

import '../../agenda/fake_agenda_repository.dart';
import '../../auth/fake_auth_repository.dart';
import '../../issues/fakes.dart';
import '../../invitations/fake_invitations_repository.dart';
import '../../profile/fake_profile_repository.dart';
import '../fake_flats_repository.dart';

const _paula = SignedIn(AppUser(id: 'paula', email: 'paula@test.local'));

Future<ProviderContainer> _pump(
  WidgetTester tester,
  FakeFlatsRepository flats,
  Widget screen,
) async {
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      // No automatic retries: a failure stays visible to the test.
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(_paula)),
        flatsRepositoryProvider.overrideWithValue(flats),
        profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
        agendaRepositoryProvider.overrideWithValue(FakeAgendaRepository()),
        invitationsRepositoryProvider.overrideWithValue(
          FakeInvitationsRepository(),
        ),
      ],
      child: MaterialApp(home: screen),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byWidget(screen)));
}

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));
  _appearanceTests();

  testWidgets('the owner sees the flat menu; a reader does not', (
    tester,
  ) async {
    final repo = FakeFlatsRepository(
      myFlat: MyFlat(flat: testFlat(), role: FlatRole.owner),
    );
    await _pump(tester, repo, const FlatDetailScreen(flatId: 'flat-1'));
    expect(find.byTooltip('Show menu'), findsOneWidget);

    repo.myFlat = MyFlat(flat: testFlat(), role: FlatRole.reader);
    await _pump(tester, repo, const FlatDetailScreen(flatId: 'flat-1'));
    expect(find.byTooltip('Show menu'), findsNothing);
    expect(find.text('Tu rol: Lector'), findsOneWidget);
  });

  testWidgets('the members row says it opens the member list', (tester) async {
    final repo = FakeFlatsRepository(
      myFlat: MyFlat(flat: testFlat(), role: FlatRole.reader),
      members: [
        FlatMember(
          userId: 'paula',
          displayName: 'Paula',
          role: FlatRole.owner,
          joinedAt: DateTime(2026, 9, 1),
        ),
      ],
    );
    await _pump(tester, repo, const FlatDetailScreen(flatId: 'flat-1'));

    // Title, hint and chevron live in the same tap target as the orbs.
    final tapTarget = find.ancestor(
      of: find.text('Miembros'),
      matching: find.byType(InkWell),
    );
    expect(tapTarget, findsOneWidget);
    expect(
      find.descendant(of: tapTarget, matching: find.text('Ver todos')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: tapTarget,
        matching: find.byIcon(Icons.chevron_right),
      ),
      findsOneWidget,
    );
  });

  group('flat home layout', () {
    Future<void> pumpAt(
      WidgetTester tester,
      Size size, {
      String? coverPath,
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pump(
        tester,
        FakeFlatsRepository(
          myFlat: MyFlat(
            flat: testFlat(coverPath: coverPath),
            role: FlatRole.owner,
          ),
          members: [
            FlatMember(
              userId: 'paula',
              displayName: 'Paula',
              role: FlatRole.owner,
              joinedAt: DateTime(2026, 9, 1),
            ),
          ],
        ),
        const FlatDetailScreen(flatId: 'flat-1'),
      );
    }

    testWidgets('a laptop window puts the flat data beside the photo', (
      tester,
    ) async {
      await pumpAt(tester, const Size(1600, 900), coverPath: 'flat-1/c');

      final photo = tester.getRect(find.byType(FlatCoverImage));
      final title = tester.getRect(find.text('Piso Lavapiés'));
      final address = tester.getRect(find.text('Calle Mayor 1'));
      expect(title.left, greaterThan(photo.right));
      expect(title.top, lessThan(photo.bottom));
      expect(address.left, greaterThan(photo.right));
    });

    testWidgets('a phone keeps the flat data under the photo', (tester) async {
      await pumpAt(tester, const Size(400, 900), coverPath: 'flat-1/c');

      final photo = tester.getRect(find.byType(FlatCoverImage));
      final title = tester.getRect(find.text('Piso Lavapiés'));
      expect(title.top, greaterThan(photo.bottom));
    });

    testWidgets('a laptop window keeps photo and notes left, flat, members and '
        'sections right', (tester) async {
      await pumpAt(tester, const Size(1600, 900), coverPath: 'flat-1/c');

      final photo = tester.getRect(find.byType(FlatCoverImage));
      final notes = tester.getRect(find.text('Nada pendiente en la agenda.'));
      final title = tester.getRect(find.text('Piso Lavapiés'));
      final members = tester.getRect(find.text('Miembros'));
      final agenda = tester.getRect(find.text('Agenda'));
      // Left column: the photo, then the notes under it.
      expect(notes.top, greaterThan(photo.bottom));
      expect(notes.right, lessThanOrEqualTo(photo.right + 1));
      // Right column: the flat's data, its members, then the sections.
      for (final block in [title, members, agenda]) {
        expect(block.left, greaterThan(photo.right));
      }
      expect(members.top, greaterThan(title.bottom));
      expect(agenda.top, greaterThan(members.bottom));
      // The photo's column is the wide one.
      expect(title.left - photo.left, greaterThan(1120 / 2));
    });

    testWidgets('a phone keeps the sections under the summary', (tester) async {
      await pumpAt(tester, const Size(400, 900));
      await tester.scrollUntilVisible(find.text('Agenda'), 200);

      final title = tester.getRect(find.text('Piso Lavapiés'));
      final agenda = tester.getRect(find.text('Agenda'));
      expect(agenda.left, lessThan(title.right));
      expect(agenda.top, greaterThan(title.bottom));
    });
  });

  group('Mis pisos layout', () {
    MyFlat flat(String id, String title) => MyFlat(
      flat: Flat(
        id: id,
        title: title,
        address: 'Calle Mayor 1',
        startDate: DateTime(2026, 9, 1),
        endDate: DateTime(2027, 6, 30),
      ),
      role: FlatRole.owner,
    );
    FakeFlatsRepository threeFlats() => FakeFlatsRepository(
      myFlat: flat('flat-1', 'Lavapiés'),
      otherFlats: [flat('flat-2', 'Cádiz'), flat('flat-3', 'Bilbao')],
    );
    List<Rect> cardRects(WidgetTester tester) => [
      for (final title in ['Lavapiés', 'Cádiz', 'Bilbao'])
        tester.getRect(
          find.ancestor(of: find.text(title), matching: find.byType(Card)),
        ),
    ];

    testWidgets('a laptop window shows the flats side by side', (tester) async {
      tester.view
        ..physicalSize = const Size(1600, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pump(tester, threeFlats(), const MyFlatsScreen());

      final rects = cardRects(tester);
      expect(rects.map((r) => r.top).toSet(), hasLength(1));
      expect(rects.map((r) => r.left).toSet(), hasLength(3));
      for (final rect in rects) {
        expect(rect.width, lessThan(1600 / 3));
      }
    });

    testWidgets('a phone keeps one flat under another', (tester) async {
      tester.view
        ..physicalSize = const Size(400, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pump(tester, threeFlats(), const MyFlatsScreen());

      final rects = cardRects(tester);
      expect(rects.map((r) => r.left).toSet(), hasLength(1));
      expect(rects.map((r) => r.top).toSet(), hasLength(3));
      expect(rects.first.width, 400 - 32);
    });

    testWidgets('two flats sit in the centre, under the button', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(1600, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pump(
        tester,
        FakeFlatsRepository(
          myFlat: flat('flat-1', 'Lavapiés'),
          otherFlats: [flat('flat-2', 'Cádiz')],
        ),
        const MyFlatsScreen(),
      );

      Rect card(String title) => tester.getRect(
        find.ancestor(of: find.text(title), matching: find.byType(Card)),
      );
      final middle = (card('Lavapiés').left + card('Cádiz').right) / 2;
      expect((middle - 800).abs(), lessThan(1));
    });

    testWidgets('the new flat button floats centred above the bottom', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(1600, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pump(tester, threeFlats(), const MyFlatsScreen());

      final button = tester.getRect(find.byType(GlowButton));
      expect((button.center.dx - 800).abs(), lessThan(1));
      expect(button.bottom, lessThanOrEqualTo(900 - 32));
      // A pill around its label, not a bar across the window.
      expect(button.width, lessThan(300));
    });

    testWidgets('a card photo is a short strip, not a tall block', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(1600, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pump(
        tester,
        FakeFlatsRepository(
          myFlat: MyFlat(
            flat: testFlat(coverPath: 'flat-1/c'),
            role: FlatRole.owner,
          ),
        ),
        const MyFlatsScreen(),
      );

      final photo = tester.getRect(
        find.descendant(
          of: find.byType(FlatCoverImage),
          matching: find.byType(AspectRatio),
        ),
      );
      expect(photo.width / photo.height, greaterThanOrEqualTo(2));
    });
  });

  testWidgets('an archived flat says it is read-only', (tester) async {
    final repo = FakeFlatsRepository(
      myFlat: MyFlat(flat: testFlat(archived: true), role: FlatRole.editor),
    );
    await _pump(tester, repo, const FlatDetailScreen(flatId: 'flat-1'));

    expect(find.text('Piso archivado'), findsOneWidget);
    expect(find.text('Solo se puede consultar.'), findsOneWidget);
    expect(find.text('Ver el cierre del periodo'), findsOneWidget);
  });

  testWidgets('the flat home shows the cover photo only when there is one', (
    tester,
  ) async {
    final repo = FakeFlatsRepository(
      myFlat: MyFlat(
        flat: testFlat(coverPath: 'flat-1/cover-1'),
        role: FlatRole.reader,
      ),
    );
    await _pump(tester, repo, const FlatDetailScreen(flatId: 'flat-1'));
    expect(find.byType(FlatCoverImage), findsOneWidget);

    repo.myFlat = MyFlat(flat: testFlat(), role: FlatRole.reader);
    await _pump(tester, repo, const FlatDetailScreen(flatId: 'flat-1'));
    expect(find.byType(FlatCoverImage), findsNothing);
  });

  testWidgets('the flat home counts pending breakdowns', (tester) async {
    final repo = FakeFlatsRepository(
      myFlat: MyFlat(flat: testFlat(), role: FlatRole.reader),
    );
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository(_paula)),
          flatsRepositoryProvider.overrideWithValue(repo),
          issuesRepositoryProvider.overrideWithValue(
            FakeIssuesRepository([
              testIssue(id: 'i1'),
              testIssue(id: 'i2', title: 'Persiana atascada'),
              testIssue(id: 'i3', status: IssueStatus.fixed),
            ]),
          ),
        ],
        child: const MaterialApp(home: FlatDetailScreen(flatId: 'flat-1')),
      ),
    );
    await tester.pumpAndSettle();

    final row = find.widgetWithText(ListTile, 'Averías');
    await tester.ensureVisible(row);
    expect(
      find.descendant(of: row, matching: find.text('2 pendientes')),
      findsOneWidget,
    );
  });

  testWidgets('an active flat offers no closing', (tester) async {
    final repo = FakeFlatsRepository(
      myFlat: MyFlat(flat: testFlat(), role: FlatRole.owner),
    );
    await _pump(tester, repo, const FlatDetailScreen(flatId: 'flat-1'));

    expect(find.text('Ver el cierre del periodo'), findsNothing);
  });

  testWidgets('a failed reload is reported instead of showing stale data', (
    tester,
  ) async {
    final repo = FakeFlatsRepository(
      myFlat: MyFlat(flat: testFlat(), role: FlatRole.owner),
    );
    final container = await _pump(
      tester,
      repo,
      const FlatDetailScreen(flatId: 'flat-1'),
    );

    repo.failNextFetchFlat = true;
    container.invalidate(flatProvider('flat-1'));
    await tester.pumpAndSettle();

    expect(find.text('Piso Lavapiés'), findsOneWidget);
    expect(
      find.textContaining('No se han podido cargar los últimos cambios'),
      findsOneWidget,
    );

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('No se han podido cargar los últimos cambios'),
      findsNothing,
    );
  });

  testWidgets('a member without a display name does not break the list', (
    tester,
  ) async {
    final repo = FakeFlatsRepository(
      myFlat: MyFlat(flat: testFlat(), role: FlatRole.owner),
      members: [
        FlatMember(
          userId: 'paula',
          displayName: 'Paula',
          role: FlatRole.owner,
          joinedAt: DateTime(2026, 9, 1),
        ),
        FlatMember(
          userId: 'ghost',
          displayName: '',
          role: FlatRole.reader,
          joinedAt: DateTime(2026, 9, 2),
        ),
      ],
    );
    await _pump(tester, repo, const MembersScreen(flatId: 'flat-1'));

    expect(find.text('Paula (tú)'), findsOneWidget);
    expect(find.text('Lector'), findsOneWidget);
    expect(find.text('?'), findsOneWidget);
    expect(find.text('No hay invitaciones.'), findsOneWidget);
  });

  testWidgets('members with a profile photo show it in their disc', (
    tester,
  ) async {
    final repo = FakeFlatsRepository(
      myFlat: MyFlat(flat: testFlat(), role: FlatRole.owner),
      members: [
        FlatMember(
          userId: 'paula',
          displayName: 'Paula',
          role: FlatRole.owner,
          joinedAt: DateTime(2026, 9, 1),
          avatarPath: 'paula/photo-1',
        ),
        FlatMember(
          userId: 'ana',
          displayName: 'Ana',
          role: FlatRole.reader,
          joinedAt: DateTime(2026, 9, 2),
        ),
      ],
    );

    for (final screen in const [
      MembersScreen(flatId: 'flat-1'),
      FlatDetailScreen(flatId: 'flat-1'),
    ]) {
      await _pump(tester, repo, screen);
      final photo = tester.widget<RemotePhoto>(find.byType(RemotePhoto));
      expect(photo.url, Uri.parse('https://storage.test/paula/photo-1'));
      // Ana has no photo: her initial stays.
      expect(find.text('A'), findsOneWidget);
    }

    await tester.pumpWidget(const SizedBox());
  });
}

void _appearanceTests() {
  testWidgets('my flats opens the appearance picker from its app bar', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeFlatsRepository(
        myFlat: MyFlat(flat: testFlat(), role: FlatRole.owner),
      ),
      const MyFlatsScreen(),
    );

    await tester.tap(find.byTooltip('Apariencia'));
    await tester.pumpAndSettle();

    expect(find.text('Oscuro'), findsOneWidget);
    for (final palette in AppPalette.values) {
      expect(find.text(palette.label), findsOneWidget);
    }
  });
}
