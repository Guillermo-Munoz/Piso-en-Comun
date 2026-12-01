import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/core/photos/photo_picker.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';
import 'package:piso_en_comun/features/issues/domain/issue.dart';
import 'package:piso_en_comun/features/issues/presentation/issue_detail_screen.dart';
import 'package:piso_en_comun/features/issues/presentation/issue_form_screen.dart';
import 'package:piso_en_comun/features/issues/presentation/issues_providers.dart';
import 'package:piso_en_comun/features/issues/presentation/issues_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/fake_photo_picker.dart';
import '../../auth/fake_auth_repository.dart';
import '../../flats/fake_flats_repository.dart';
import '../fakes.dart';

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
  required FakeIssuesRepository repo,
  String location = '/flats/flat-1/issues',
  String userId = 'ana',
  FlatRole role = FlatRole.editor,
  bool archived = false,
  FakePhotoPicker? picker,
}) async {
  final router = GoRouter(
    initialLocation: '/flats/flat-1/issues',
    routes: [
      GoRoute(
        path: '/flats/:flatId/issues',
        builder: (_, state) =>
            IssuesScreen(flatId: state.pathParameters['flatId']!),
        routes: [
          GoRoute(
            path: 'new',
            builder: (_, state) =>
                IssueFormScreen(flatId: state.pathParameters['flatId']!),
          ),
          GoRoute(
            path: ':issueId',
            builder: (_, state) => IssueDetailScreen(
              flatId: state.pathParameters['flatId']!,
              issueId: state.pathParameters['issueId']!,
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/flats/:flatId/agenda/new',
        builder: (_, state) => Scaffold(
          body: Text(
            'Nueva actividad: ${state.uri.queryParameters['title']} / '
            '${state.uri.queryParameters['category']}',
          ),
        ),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(
          FakeAuthRepository(
            SignedIn(AppUser(id: userId, email: '$userId@test.local')),
          ),
        ),
        flatsRepositoryProvider.overrideWithValue(
          FakeFlatsRepository(
            myFlat: MyFlat(
              flat: testFlat(archived: archived),
              role: role,
            ),
            members: _members,
          ),
        ),
        issuesRepositoryProvider.overrideWithValue(repo),
        photoPickerProvider.overrideWithValue(picker ?? FakePhotoPicker()),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  if (location != '/flats/flat-1/issues') router.push(location);
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  group('Averías list', () {
    testWidgets(
      'pending breakdowns come first, with status, reporter and date',
      (tester) async {
        await _pump(
          tester,
          repo: FakeIssuesRepository([
            testIssue(
              id: 'fixed',
              title: 'Persiana',
              createdBy: 'paula',
              status: IssueStatus.fixed,
              createdAt: DateTime(2026, 10, 5),
            ),
            testIssue(
              id: 'pending',
              title: 'Grifo roto',
              photoPath: 'flat-1/pending',
              createdAt: DateTime(2026, 10, 1),
            ),
          ]),
        );

        expect(
          tester.getTopLeft(find.text('Grifo roto')).dy,
          lessThan(tester.getTopLeft(find.text('Persiana')).dy),
        );
        expect(find.text('Pendiente'), findsOneWidget);
        expect(find.text('Arreglada'), findsOneWidget);
        expect(find.text('Ana · 1 oct 2026'), findsOneWidget);
        expect(find.text('Paula · 5 oct 2026'), findsOneWidget);
      },
    );

    testWidgets('a reader sees breakdowns but cannot report them', (
      tester,
    ) async {
      await _pump(
        tester,
        repo: FakeIssuesRepository(),
        role: FlatRole.reader,
        userId: 'marcos',
      );

      expect(find.text('No hay averías avisadas.'), findsOneWidget);
      expect(find.text('Avisar de una avería'), findsNothing);
    });

    testWidgets('an editor reports from the list', (tester) async {
      await _pump(tester, repo: FakeIssuesRepository([testIssue()]));

      expect(find.text('Avisar de una avería'), findsOneWidget);
    });

    testWidgets('an archived flat accepts no reports', (tester) async {
      await _pump(
        tester,
        repo: FakeIssuesRepository([testIssue()]),
        archived: true,
      );

      expect(find.text('Avisar de una avería'), findsNothing);
    });
  });

  group('Avisar de una avería', () {
    testWidgets('a report with a photo from the gallery is sent with it', (
      tester,
    ) async {
      final repo = FakeIssuesRepository();
      final picker = FakePhotoPicker(testPhoto());
      await _pump(tester, repo: repo, picker: picker);

      await _tapVisible(tester, find.text('Avisar de una avería'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Qué se ha roto'),
        'Grifo roto',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Descripción (opcional)'),
        'Gotea sin parar',
      );
      await _tapVisible(tester, find.text('Añadir foto'));
      await _tapVisible(tester, find.text('Elegir de la galería'));

      expect(picker.sources, [PhotoSource.gallery]);
      expect(find.text('Quitar foto'), findsOneWidget);

      await _tapVisible(tester, find.text('Enviar aviso'));

      final report = repo.reports.single;
      expect(report.draft.title, 'Grifo roto');
      expect(report.draft.description, 'Gotea sin parar');
      expect(report.photo, isNotNull);
      // Back on the list, which shows the new breakdown.
      expect(find.text('Grifo roto'), findsOneWidget);
      expect(find.text('Avería avisada.'), findsOneWidget);
    });

    testWidgets('a report without a photo is sent without one', (tester) async {
      final repo = FakeIssuesRepository();
      await _pump(tester, repo: repo, location: '/flats/flat-1/issues/new');

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Qué se ha roto'),
        'Persiana',
      );
      await _tapVisible(tester, find.text('Enviar aviso'));

      expect(repo.reports.single.photo, isNull);
      expect(repo.reports.single.draft.title, 'Persiana');
    });

    testWidgets('a camera that fails says so instead of nothing', (
      tester,
    ) async {
      await _pump(
        tester,
        repo: FakeIssuesRepository(),
        location: '/flats/flat-1/issues/new',
        picker: _FailingPhotoPicker(),
      );

      await _tapVisible(tester, find.text('Añadir foto'));
      await _tapVisible(tester, find.text('Hacer una foto'));

      expect(find.text('Algo ha fallado. Inténtalo de nuevo.'), findsOneWidget);
      expect(find.text('Añadir foto'), findsOneWidget);
    });

    testWidgets('a removed photo is not sent', (tester) async {
      final repo = FakeIssuesRepository();
      await _pump(
        tester,
        repo: repo,
        location: '/flats/flat-1/issues/new',
        picker: FakePhotoPicker(testPhoto()),
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Qué se ha roto'),
        'Persiana',
      );
      await _tapVisible(tester, find.text('Añadir foto'));
      await _tapVisible(tester, find.text('Hacer una foto'));
      await _tapVisible(tester, find.text('Quitar foto'));
      await _tapVisible(tester, find.text('Enviar aviso'));

      expect(repo.reports.single.photo, isNull);
    });

    testWidgets('a title is required', (tester) async {
      final repo = FakeIssuesRepository();
      await _pump(tester, repo: repo, location: '/flats/flat-1/issues/new');

      await _tapVisible(tester, find.text('Enviar aviso'));

      expect(find.text('Di qué se ha roto.'), findsOneWidget);
      expect(repo.reports, isEmpty);
    });

    testWidgets('a failed report is retried with the same id', (tester) async {
      final repo = FakeIssuesRepository()
        ..reportErrors.add(
          const PostgrestException(message: 'flat_archived', code: 'P0001'),
        );
      await _pump(
        tester,
        repo: repo,
        location: '/flats/flat-1/issues/new',
        picker: FakePhotoPicker(testPhoto()),
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Qué se ha roto'),
        'Grifo roto',
      );
      await _tapVisible(tester, find.text('Añadir foto'));
      await _tapVisible(tester, find.text('Elegir de la galería'));
      await _tapVisible(tester, find.text('Enviar aviso'));

      expect(
        find.text('El piso está archivado: solo se puede consultar.'),
        findsOneWidget,
      );

      await _tapVisible(tester, find.text('Reintentar'));

      expect(repo.reports, hasLength(2));
      expect(repo.reports.last.draft.id, repo.reports.first.draft.id);
      expect(repo.reports.last.photo, isNotNull);
    });
  });

  group('Avería detail', () {
    testWidgets('shows the description, reporter and status', (tester) async {
      await _pump(
        tester,
        repo: FakeIssuesRepository([
          testIssue(description: 'Gotea sin parar', photoPath: 'flat-1/i1'),
        ]),
        location: '/flats/flat-1/issues/i1',
      );

      expect(find.text('Grifo roto'), findsOneWidget);
      expect(find.text('Gotea sin parar'), findsOneWidget);
      expect(find.text('Avisó Ana el 1 oct 2026'), findsOneWidget);
      expect(find.text('Pendiente'), findsOneWidget);
    });

    testWidgets('an editor marks it as fixed and back to pending', (
      tester,
    ) async {
      final repo = FakeIssuesRepository([testIssue(createdBy: 'paula')]);
      await _pump(tester, repo: repo, location: '/flats/flat-1/issues/i1');

      await _tapVisible(tester, find.text('Marcar como arreglada'));

      expect(repo.statusChanges, [('i1', true)]);
      expect(find.text('Arreglada'), findsOneWidget);
      expect(find.text('Arreglada el 2 oct 2026 por Ana'), findsOneWidget);

      await _tapVisible(tester, find.text('Volver a pendiente'));

      expect(repo.statusChanges, [('i1', true), ('i1', false)]);
      expect(find.text('Pendiente'), findsOneWidget);
    });

    testWidgets('a reader only reads', (tester) async {
      await _pump(
        tester,
        repo: FakeIssuesRepository([testIssue()]),
        location: '/flats/flat-1/issues/i1',
        role: FlatRole.reader,
        userId: 'marcos',
      );

      expect(find.text('Marcar como arreglada'), findsNothing);
      expect(find.text('Programar visita del técnico'), findsNothing);
      expect(find.text('Eliminar'), findsNothing);
    });

    testWidgets('the author deletes it after confirming', (tester) async {
      final repo = FakeIssuesRepository([testIssue()]);
      await _pump(tester, repo: repo, location: '/flats/flat-1/issues/i1');

      await _tapVisible(tester, find.text('Eliminar'));
      expect(find.text('¿Eliminar la avería?'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(repo.deleted, isEmpty);

      await _tapVisible(tester, find.text('Eliminar'));
      await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
      await tester.pumpAndSettle();

      expect(repo.deleted, ['i1']);
      expect(find.text('No hay averías avisadas.'), findsOneWidget);
    });

    testWidgets('an editor cannot delete someone else\'s breakdown', (
      tester,
    ) async {
      await _pump(
        tester,
        repo: FakeIssuesRepository([testIssue(createdBy: 'paula')]),
        location: '/flats/flat-1/issues/i1',
      );

      expect(find.text('Marcar como arreglada'), findsOneWidget);
      expect(find.text('Eliminar'), findsNothing);
    });

    testWidgets('the owner deletes anyone\'s breakdown', (tester) async {
      await _pump(
        tester,
        repo: FakeIssuesRepository([testIssue(createdBy: 'ana')]),
        location: '/flats/flat-1/issues/i1',
        role: FlatRole.owner,
        userId: 'paula',
      );

      expect(find.text('Eliminar'), findsOneWidget);
    });

    testWidgets('scheduling the technician opens the agenda prefilled', (
      tester,
    ) async {
      await _pump(
        tester,
        repo: FakeIssuesRepository([testIssue()]),
        location: '/flats/flat-1/issues/i1',
      );

      await _tapVisible(tester, find.text('Programar visita del técnico'));

      expect(
        find.text('Nueva actividad: Grifo roto / technician'),
        findsOneWidget,
      );
    });
  });
}

/// The system camera refused, for example because permission was denied.
class _FailingPhotoPicker extends FakePhotoPicker {
  @override
  Future<PickedPhoto?> pick(PhotoSource source) async =>
      throw PlatformException(code: 'camera_access_denied');
}
