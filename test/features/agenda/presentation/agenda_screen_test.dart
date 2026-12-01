import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/core/widgets/glow.dart';
import 'package:piso_en_comun/features/agenda/domain/activity.dart';
import 'package:piso_en_comun/features/agenda/presentation/agenda_providers.dart';
import 'package:piso_en_comun/features/agenda/presentation/agenda_screen.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';

import '../../auth/fake_auth_repository.dart';
import '../../flats/fake_flats_repository.dart';
import '../fake_agenda_repository.dart';

const _paula = SignedIn(AppUser(id: 'paula', email: 'paula@test.local'));

Activity _plumber({String id = 'a1', String start = '17:00'}) => Activity(
  id: id,
  flatId: 'flat-1',
  createdBy: 'ana',
  title: 'Visita del fontanero',
  date: DateTime(2026, 10, 6),
  startTime: LocalTime.parse(start),
  category: ActivityCategory.technician,
  area: 'Baño',
);

Future<void> _pump(
  WidgetTester tester,
  FakeAgendaRepository agenda, {
  FlatRole role = FlatRole.owner,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(_paula)),
        flatsRepositoryProvider.overrideWithValue(
          FakeFlatsRepository(
            myFlat: MyFlat(flat: testFlat(), role: role),
          ),
        ),
        agendaRepositoryProvider.overrideWithValue(agenda),
      ],
      child: const MaterialApp(home: AgendaScreen(flatId: 'flat-1')),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  testWidgets('shows activities grouped under their day', (tester) async {
    await _pump(tester, FakeAgendaRepository([_plumber()]));

    expect(find.text('martes, 6 oct 2026'), findsOneWidget);
    expect(find.text('Visita del fontanero'), findsOneWidget);
    expect(find.textContaining('17:00'), findsOneWidget);
  });

  group('note width', () {
    Future<double> noteWidthAt(WidgetTester tester, double screenWidth) async {
      await tester.binding.setSurfaceSize(Size(screenWidth, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await _pump(
        tester,
        FakeAgendaRepository([
          _plumber(),
          _plumber(id: 'a2', start: '19:00'),
        ]),
      );
      return tester.getSize(find.byType(GlowTile).first).width;
    }

    testWidgets('a phone shows one full-width note per row', (tester) async {
      // 16 px of list padding on each side.
      expect(await noteWidthAt(tester, 360), 360 - 32);
    });

    testWidgets('a tablet shows two notes per row', (tester) async {
      expect(await noteWidthAt(tester, 800), (800 - 32 - 14) / 2);
    });
  });

  testWidgets('a change from another device appears without reloading', (
    tester,
  ) async {
    final agenda = FakeAgendaRepository([_plumber()]);
    await _pump(tester, agenda);
    expect(find.textContaining('17:00'), findsOneWidget);

    agenda.activities = [_plumber(start: '18:00')];
    agenda.emitChange();
    await tester.pumpAndSettle();

    expect(find.textContaining('18:00'), findsOneWidget);
    expect(find.textContaining('17:00'), findsNothing);
  });

  testWidgets('a recovered connection reloads the agenda and says so', (
    tester,
  ) async {
    final agenda = FakeAgendaRepository([_plumber()]);
    await _pump(tester, agenda);
    final before = agenda.fetchCalls;

    agenda.activities = [_plumber(start: '18:00')];
    agenda.emitReconnected();
    await tester.pumpAndSettle();

    expect(agenda.fetchCalls, greaterThan(before));
    expect(find.textContaining('18:00'), findsOneWidget);
    expect(
      find.text('Conexión recuperada: agenda actualizada.'),
      findsOneWidget,
    );
  });

  testWidgets('returning to the app reloads the agenda', (tester) async {
    final agenda = FakeAgendaRepository([_plumber()]);
    await _pump(tester, agenda);
    final before = agenda.fetchCalls;

    // Leaving and coming back goes through every intermediate state.
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();

    expect(agenda.fetchCalls, greaterThan(before));
  });

  testWidgets('the empty state names the selected day and category', (
    tester,
  ) async {
    await _pump(tester, FakeAgendaRepository([_plumber()]));

    await tester.tap(find.widgetWithText(FilterChip, 'Compras'));
    await tester.pumpAndSettle();

    expect(find.text('No hay actividades de compras comunes.'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Compras'));
    await tester.tap(find.byTooltip('Elegir día'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('7'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(
      find.text('No hay actividades el miércoles, 7 oct 2026.'),
      findsOneWidget,
    );
  });

  testWidgets('a reader cannot add activities', (tester) async {
    await _pump(tester, FakeAgendaRepository(), role: FlatRole.reader);
    expect(find.text('Nueva actividad'), findsNothing);

    await _pump(tester, FakeAgendaRepository());
    expect(find.text('Nueva actividad'), findsOneWidget);
  });
}
