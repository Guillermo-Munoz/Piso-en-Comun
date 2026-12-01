import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/app/router.dart';
import 'package:piso_en_comun/features/agenda/domain/activity.dart';
import 'package:piso_en_comun/features/agenda/presentation/activity_form_screen.dart';
import 'package:piso_en_comun/features/agenda/presentation/agenda_providers.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';

import '../../auth/fake_auth_repository.dart';
import '../../flats/fake_flats_repository.dart';
import '../fake_agenda_repository.dart';

Future<void> _pumpNew(WidgetTester tester, ActivityFormScreen screen) async {
  final router = GoRouter(
    initialLocation: '/agenda',
    routes: [
      GoRoute(
        path: '/agenda',
        builder: (_, _) => const Scaffold(body: Text('Agenda')),
        routes: [GoRoute(path: 'new', builder: (_, _) => screen)],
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
            const SignedIn(AppUser(id: 'ana', email: 'ana@test.local')),
          ),
        ),
        flatsRepositoryProvider.overrideWithValue(
          FakeFlatsRepository(
            myFlat: MyFlat(flat: testFlat(), role: FlatRole.editor),
          ),
        ),
        agendaRepositoryProvider.overrideWithValue(FakeAgendaRepository()),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  router.push('/agenda/new');
  await tester.pumpAndSettle();
}

String _titleText(WidgetTester tester) => tester
    .widget<TextFormField>(find.byType(TextFormField).first)
    .controller!
    .text;

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  testWidgets(
    'a breakdown opens a new activity with its title and the technician category',
    (tester) async {
      await _pumpNew(
        tester,
        const ActivityFormScreen(
          flatId: 'flat-1',
          initialTitle: 'Grifo roto',
          initialCategory: ActivityCategory.technician,
        ),
      );

      expect(_titleText(tester), 'Grifo roto');
      expect(find.text('Visitas del técnico'), findsOneWidget);
      // Still a new activity, not an edit.
      expect(find.text('Nueva actividad'), findsOneWidget);
      expect(find.text('Crear actividad'), findsOneWidget);
    },
  );

  testWidgets('without parameters the new activity form opens empty', (
    tester,
  ) async {
    await _pumpNew(tester, const ActivityFormScreen(flatId: 'flat-1'));

    expect(_titleText(tester), isEmpty);
    expect(find.text('Visitas del técnico'), findsNothing);
    expect(find.text('Nueva actividad'), findsOneWidget);
    expect(find.text('Crear actividad'), findsOneWidget);
  });

  group('the new-activity route', () {
    test('reads the title and category from the query', () {
      final screen = newActivityScreen('flat-1', {
        'title': 'Grifo roto',
        'category': 'technician',
      });

      expect(screen.flatId, 'flat-1');
      expect(screen.activityId, isNull);
      expect(screen.initialTitle, 'Grifo roto');
      expect(screen.initialCategory, ActivityCategory.technician);
    });

    test('ignores an unknown category', () {
      final screen = newActivityScreen('flat-1', {'category': 'plumber'});

      expect(screen.initialCategory, isNull);
    });

    test('without a query opens the form empty', () {
      final screen = newActivityScreen('flat-1', const {});

      expect(screen.initialTitle, isNull);
      expect(screen.initialCategory, isNull);
    });
  });
}
