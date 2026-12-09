import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/core/photos/photo_picker.dart';
import 'package:piso_en_comun/core/widgets/glow.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flat_cover.dart';
import 'package:piso_en_comun/features/flats/presentation/flat_form_screen.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';
import 'package:piso_en_comun/features/flats/presentation/my_flats_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/fake_photo_picker.dart';
import '../../auth/fake_auth_repository.dart';
import '../fake_flats_repository.dart';

const _paula = SignedIn(AppUser(id: 'paula', email: 'paula@test.local'));

/// Opens [location] over a home page, so the form can pop back to it.
Future<void> _pumpAt(
  WidgetTester tester,
  FakeFlatsRepository flats,
  String location, {
  FakePhotoPicker? picker,
}) async {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('Inicio')),
      ),
      GoRoute(path: '/new', builder: (_, _) => const FlatFormScreen()),
      GoRoute(
        path: '/edit',
        builder: (_, _) => const FlatFormScreen(flatId: 'flat-1'),
      ),
      GoRoute(path: '/flats', builder: (_, _) => const MyFlatsScreen()),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(_paula)),
        flatsRepositoryProvider.overrideWithValue(flats),
        photoPickerProvider.overrideWithValue(picker ?? FakePhotoPicker()),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  router.push(location);
  await tester.pumpAndSettle();
}

FakeFlatsRepository _repo({
  FlatRole role = FlatRole.owner,
  String? coverPath,
}) => FakeFlatsRepository(
  myFlat: MyFlat(
    flat: testFlat(coverPath: coverPath),
    role: role,
  ),
);

Future<void> _tap(WidgetTester tester, String text) async {
  final target = find.text(text);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  testWidgets('the owner adds a cover photo from the gallery', (tester) async {
    final repo = _repo();
    final picker = FakePhotoPicker(testPhoto());
    await _pumpAt(tester, repo, '/edit', picker: picker);
    expect(find.text('Quitar foto'), findsNothing);

    await _tap(tester, 'Añadir foto');
    await _tap(tester, 'Elegir de la galería');

    expect(picker.sources, [PhotoSource.gallery]);
    expect(repo.coverCalls, ['set flat-1']);
    expect(find.byType(FlatCoverImage), findsOneWidget);
    expect(find.text('Cambiar foto'), findsOneWidget);
    expect(find.text('Quitar foto'), findsOneWidget);
  });

  testWidgets('cancelling the picker uploads nothing', (tester) async {
    final repo = _repo();
    await _pumpAt(tester, repo, '/edit', picker: FakePhotoPicker());

    await _tap(tester, 'Añadir foto');
    await _tap(tester, 'Hacer una foto');

    expect(repo.coverCalls, isEmpty);
    expect(find.text('Añadir foto'), findsOneWidget);
  });

  testWidgets('the owner removes the cover photo', (tester) async {
    final repo = _repo(coverPath: 'flat-1/cover-0');
    await _pumpAt(tester, repo, '/edit');
    expect(find.text('Cambiar foto'), findsOneWidget);

    await _tap(tester, 'Quitar foto');
    await _tap(tester, 'Quitar');

    expect(repo.coverCalls, ['remove flat-1']);
    expect(find.text('Añadir foto'), findsOneWidget);
    expect(find.text('Quitar foto'), findsNothing);
  });

  testWidgets('a refused cover change shows why', (tester) async {
    final repo = _repo()
      ..coverError = const PostgrestException(message: 'flat_archived');
    await _pumpAt(tester, repo, '/edit', picker: FakePhotoPicker(testPhoto()));

    await _tap(tester, 'Añadir foto');
    await _tap(tester, 'Elegir de la galería');

    expect(
      find.text('El piso está archivado: solo se puede consultar.'),
      findsOneWidget,
    );
    expect(find.text('Añadir foto'), findsOneWidget);
  });

  testWidgets('a new flat has no cover photo yet', (tester) async {
    await _pumpAt(tester, _repo(), '/new');

    expect(find.text('Nuevo piso'), findsWidgets);
    expect(find.text('Añadir foto'), findsNothing);
  });

  testWidgets('only the owner can change the cover photo', (tester) async {
    await _pumpAt(tester, _repo(role: FlatRole.editor), '/edit');

    expect(find.text('Editar piso'), findsOneWidget);
    expect(find.text('Añadir foto'), findsNothing);
  });

  testWidgets('saving the flat data still updates the flat', (tester) async {
    final repo = _repo();
    await _pumpAt(tester, repo, '/edit');

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Piso Lavapiés'),
      'Piso Malasaña',
    );
    await _tap(tester, 'Guardar cambios');

    expect(repo.updatedDrafts.single.title, 'Piso Malasaña');
    expect(repo.coverCalls, isEmpty);
    expect(find.text('Inicio'), findsOneWidget);
  });

  testWidgets('a flat card shows the cover instead of the magnet', (
    tester,
  ) async {
    await _pumpAt(tester, _repo(coverPath: 'flat-1/cover-0'), '/flats');

    expect(find.byType(FlatCoverImage), findsOneWidget);
    expect(find.byType(MemberOrb), findsNothing);
  });

  testWidgets('a flat card without a cover keeps its magnet', (tester) async {
    await _pumpAt(tester, _repo(), '/flats');

    expect(find.byType(FlatCoverImage), findsNothing);
    expect(find.byType(MemberOrb), findsOneWidget);
  });

  group('flat card photo', () {
    testWidgets('the cover fills the width of the card', (tester) async {
      await _pumpAt(tester, _repo(coverPath: 'flat-1/cover-0'), '/flats');

      final cover = find.byType(FlatCoverImage);
      expect(tester.widget<FlatCoverImage>(cover).size, isNull);
      expect(tester.getSize(cover).width, greaterThan(250));
    });

    testWidgets('on a wide desktop window the cover stays a banner', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1600, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await _pumpAt(tester, _repo(coverPath: 'flat-1/cover-0'), '/flats');

      final size = tester.getSize(
        find.descendant(
          of: find.byType(FlatCoverImage),
          matching: find.byType(AspectRatio),
        ),
      );
      expect(size.width, lessThanOrEqualTo(maxCoverBannerWidth));
      expect(size.height, lessThanOrEqualTo(maxCoverBannerWidth * 9 / 16));
    });

    testWidgets('the owner changes the cover from the card', (tester) async {
      final repo = _repo(coverPath: 'flat-1/cover-0');
      final picker = FakePhotoPicker(testPhoto());
      await _pumpAt(tester, repo, '/flats', picker: picker);

      await tester.tap(find.byTooltip('Cambiar foto'));
      await tester.pumpAndSettle();
      await _tap(tester, 'Hacer una foto');

      expect(picker.sources, [PhotoSource.camera]);
      expect(repo.coverCalls, ['set flat-1']);
    });

    testWidgets('the owner adds a cover from a card without one', (
      tester,
    ) async {
      final repo = _repo();
      await _pumpAt(
        tester,
        repo,
        '/flats',
        picker: FakePhotoPicker(testPhoto()),
      );

      await tester.tap(find.byTooltip('Añadir foto'));
      await tester.pumpAndSettle();
      await _tap(tester, 'Elegir de la galería');

      expect(repo.coverCalls, ['set flat-1']);
    });

    testWidgets('a refused change from the card says why', (tester) async {
      final repo = _repo()
        ..coverError = const PostgrestException(message: 'flat_archived');
      await _pumpAt(
        tester,
        repo,
        '/flats',
        picker: FakePhotoPicker(testPhoto()),
      );

      await tester.tap(find.byTooltip('Añadir foto'));
      await tester.pumpAndSettle();
      await _tap(tester, 'Elegir de la galería');

      expect(
        find.text('El piso está archivado: solo se puede consultar.'),
        findsOneWidget,
      );
    });

    testWidgets('only the owner of an active flat gets the photo button', (
      tester,
    ) async {
      await _pumpAt(tester, _repo(role: FlatRole.editor), '/flats');
      expect(find.byTooltip('Añadir foto'), findsNothing);

      await _pumpAt(
        tester,
        FakeFlatsRepository(
          myFlat: MyFlat(flat: testFlat(archived: true), role: FlatRole.owner),
        ),
        '/flats',
      );
      expect(find.byTooltip('Añadir foto'), findsNothing);
    });
  });
}
