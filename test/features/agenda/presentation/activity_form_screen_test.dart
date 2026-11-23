import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/features/agenda/domain/activity.dart';
import 'package:piso_en_comun/features/agenda/presentation/activity_form_screen.dart';
import 'package:piso_en_comun/features/agenda/presentation/agenda_providers.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/fake_auth_repository.dart';
import '../../flats/fake_flats_repository.dart';
import '../fake_agenda_repository.dart';

const _ana = SignedIn(AppUser(id: 'ana', email: 'ana@test.local'));

final _plumber = Activity(
  id: 'a1',
  flatId: 'flat-1',
  createdBy: 'ana',
  title: 'Visita del fontanero',
  date: DateTime(2026, 10, 6),
  startTime: const LocalTime(17, 0),
  category: ActivityCategory.technician,
);

Future<void> _pumpEdit(
  WidgetTester tester,
  FakeAgendaRepository agenda, {
  String activityId = 'a1',
}) async {
  final router = GoRouter(
    initialLocation: '/agenda',
    routes: [
      GoRoute(
        path: '/agenda',
        builder: (_, _) => const Scaffold(body: Text('Agenda')),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (_, _) =>
                ActivityFormScreen(flatId: 'flat-1', activityId: activityId),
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
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(_ana)),
        flatsRepositoryProvider.overrideWithValue(
          FakeFlatsRepository(
            myFlat: MyFlat(flat: testFlat(), role: FlatRole.editor),
          ),
        ),
        agendaRepositoryProvider.overrideWithValue(agenda),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  router.push('/agenda/edit');
  await tester.pumpAndSettle();
}

Future<void> _tapSave(WidgetTester tester) async {
  final save = find.text('Guardar cambios');
  await tester.ensureVisible(save);
  await tester.tap(save);
}

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  testWidgets('saving an edit keeps the id and returns to the agenda', (
    tester,
  ) async {
    final agenda = FakeAgendaRepository([_plumber]);
    await _pumpEdit(tester, agenda);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Visita del fontanero'),
      'Visita del fontanero (urgente)',
    );
    await _tapSave(tester);
    await tester.pumpAndSettle();

    expect(agenda.saved.single.id, 'a1');
    expect(agenda.saved.single.title, 'Visita del fontanero (urgente)');
    expect(find.text('Agenda'), findsOneWidget);
  });

  testWidgets('tapping save twice sends one request', (tester) async {
    final agenda = FakeAgendaRepository([_plumber])
      ..saveCompleter = Completer<void>();
    await _pumpEdit(tester, agenda);

    await _tapSave(tester);
    await tester.pump();
    // While saving, the button shows a spinner instead of its label.
    await tester.tap(find.byType(FilledButton), warnIfMissed: false);
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    expect(agenda.saveCalls, 1);
    agenda.saveCompleter!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('an archived flat explains why the activity was not saved', (
    tester,
  ) async {
    final agenda = FakeAgendaRepository([_plumber])
      ..saveError = const PostgrestException(
        message: 'flat_archived',
        code: 'P0001',
      );
    await _pumpEdit(tester, agenda);

    await _tapSave(tester);
    await tester.pumpAndSettle();

    expect(
      find.text('El piso está archivado: solo se puede consultar.'),
      findsOneWidget,
    );
    expect(find.text('Agenda'), findsNothing);
  });

  testWidgets('an activity that no longer exists says so', (tester) async {
    await _pumpEdit(tester, FakeAgendaRepository(), activityId: 'gone');

    expect(
      find.text('Esta actividad ya no existe o no tienes acceso.'),
      findsOneWidget,
    );
  });
}
