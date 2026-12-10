import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/core/money/money.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/expenses/domain/expense.dart';
import 'package:piso_en_comun/features/expenses/domain/split.dart';
import 'package:piso_en_comun/features/expenses/presentation/expense_form_screen.dart';
import 'package:piso_en_comun/features/expenses/presentation/expense_stats_view.dart';
import 'package:piso_en_comun/features/expenses/presentation/expenses_csv.dart';
import 'package:piso_en_comun/features/expenses/presentation/expenses_providers.dart';
import 'package:piso_en_comun/features/expenses/presentation/expenses_screen.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';

import '../../auth/fake_auth_repository.dart';
import '../../flats/fake_flats_repository.dart';
import '../fake_expenses_repository.dart';

const _paula = SignedIn(AppUser(id: 'paula', email: 'paula@test.local'));

final _members = [
  for (final (id, name, role) in [
    ('paula', 'Paula', FlatRole.owner),
    ('ana', 'Ana', FlatRole.editor),
    ('marcos', 'Marcos', FlatRole.reader),
  ])
    FlatMember(
      userId: id,
      displayName: name,
      role: role,
      joinedAt: DateTime(2026, 9, 1),
    ),
];

Expense _equal(String id, String title, int amount, List<String> people) {
  final shares = splitEqually(totalCents: amount, participantIds: people);
  return Expense(
    id: id,
    flatId: 'flat-1',
    createdBy: 'paula',
    paidBy: 'paula',
    title: title,
    amountCents: amount,
    date: DateTime(2026, 10, 2),
    category: ExpenseCategory.bills,
    splitMode: SplitMode.equal,
    shares: shares,
  );
}

Future<void> _pump(
  WidgetTester tester,
  FakeExpensesRepository expenses, {
  required String location,
  FlatRole role = FlatRole.owner,
  List<FlatMember>? members,
  ExpensesCsvSaver? csvSaver,
}) async {
  final router = GoRouter(
    initialLocation: '/expenses',
    routes: [
      GoRoute(
        path: '/expenses',
        builder: (_, _) => const ExpensesScreen(flatId: 'flat-1'),
        routes: [
          GoRoute(
            path: 'new',
            builder: (_, _) => const ExpenseFormScreen(flatId: 'flat-1'),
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
            myFlat: MyFlat(flat: testFlat(), role: role),
            members: members ?? _members,
          ),
        ),
        expensesRepositoryProvider.overrideWithValue(expenses),
        if (csvSaver != null)
          expensesCsvSaverProvider.overrideWithValue(csvSaver),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  if (location != '/expenses') router.push(location);
  await tester.pumpAndSettle();
}

Future<void> _enterAmount(WidgetTester tester, String label, String value) =>
    tester.enterText(find.widgetWithText(TextFormField, label), value);

/// Opens "Pagado por" and picks [name] from the menu.
Future<void> _choosePayer(WidgetTester tester, String name) async {
  final field = find.byKey(const Key('paid-by'));
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text(name).last);
  await tester.pumpAndSettle();
}

class _RecordingCsvSaver implements ExpensesCsvSaver {
  _RecordingCsvSaver({this.result = true});

  final bool result;
  final saved = <(String, String)>[];

  @override
  Future<bool> save(String csv, String fileName) async {
    saved.add((csv, fileName));
    return result;
  }
}

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  testWidgets('the summary reproduces the reference example of the brief', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeExpensesRepository([
        _equal('e1', 'Factura', 9000, ['paula', 'ana', 'marcos']),
        _equal('e2', 'Compra', 2400, ['paula', 'ana']),
      ]),
      location: '/expenses',
    );

    await tester.tap(find.text('Resumen'));
    await tester.pumpAndSettle();

    expect(find.text('114,00 €'), findsOneWidget);
    expect(find.text('Debe recibir +72,00 €'), findsOneWidget);
    expect(find.text('Debe aportar −42,00 €'), findsOneWidget);
    expect(find.text('Debe aportar −30,00 €'), findsOneWidget);
  });

  testWidgets('on a narrow phone each name stays on one line', (tester) async {
    // A 360 dp phone with large text, like the demo device.
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(
      tester,
      FakeExpensesRepository([
        _equal('e1', 'Fianza', 120000, ['paula', 'ana', 'marcos']),
      ]),
      location: '/expenses',
    );

    await tester.tap(find.text('Resumen'));
    await tester.pumpAndSettle();

    // The list is lazy: check the cards this short screen has built.
    expect(find.textContaining('Debe '), findsWidgets);
    final lineHeight = tester.getSize(find.text('Total gastado')).height;
    final shown = [
      for (final name in ['Paula', 'Ana', 'Marcos'])
        if (find.text(name).evaluate().isNotEmpty) name,
    ];
    expect(shown, isNotEmpty);
    for (final name in shown) {
      expect(
        tester.getSize(find.text(name).first).height,
        lessThan(lineHeight * 1.5),
        reason: '$name wrapped onto several lines',
      );
    }
  });

  testWidgets('a member with nothing pending shows "Al día"', (tester) async {
    await _pump(tester, FakeExpensesRepository(), location: '/expenses');

    await tester.tap(find.text('Resumen'));
    await tester.pumpAndSettle();

    expect(find.text('Al día'), findsNWidgets(3));
  });

  group('CSV export', () {
    testWidgets('saves the expenses and the balances as a CSV file', (
      tester,
    ) async {
      final saver = _RecordingCsvSaver();
      await _pump(
        tester,
        FakeExpensesRepository([
          _equal('e1', 'Factura de la luz', 9000, ['paula', 'ana', 'marcos']),
        ]),
        location: '/expenses',
        csvSaver: saver,
      );

      await tester.tap(find.byTooltip('Exportar CSV'));
      await tester.pumpAndSettle();

      expect(saver.saved, hasLength(1));
      final (csv, fileName) = saver.saved.single;
      expect(fileName, 'gastos-piso-lavapies.csv');
      expect(csv, contains('Factura de la luz;Facturas;90,00;Paula'));
      expect(csv, contains('Resumen de saldos'));
      expect(csv, contains('Paula;90,00;30,00;60,00;Debe recibir'));
      expect(find.text('CSV guardado.'), findsOneWidget);
    });

    testWidgets('a reader can export too', (tester) async {
      final saver = _RecordingCsvSaver();
      await _pump(
        tester,
        FakeExpensesRepository(),
        location: '/expenses',
        role: FlatRole.reader,
        csvSaver: saver,
      );

      await tester.tap(find.byTooltip('Exportar CSV'));
      await tester.pumpAndSettle();

      expect(saver.saved, hasLength(1));
    });

    testWidgets('cancelling the save dialog shows no message', (tester) async {
      await _pump(
        tester,
        FakeExpensesRepository(),
        location: '/expenses',
        csvSaver: _RecordingCsvSaver(result: false),
      );

      await tester.tap(find.byTooltip('Exportar CSV'));
      await tester.pumpAndSettle();

      expect(find.text('CSV guardado.'), findsNothing);
    });
  });

  testWidgets('a reader cannot add expenses', (tester) async {
    await _pump(
      tester,
      FakeExpensesRepository(),
      location: '/expenses',
      role: FlatRole.reader,
    );
    expect(find.text('Nuevo gasto'), findsNothing);
  });

  testWidgets('equal split previews 3,34 / 3,33 / 3,33 in selection order', (
    tester,
  ) async {
    final repo = FakeExpensesRepository();
    await _pump(tester, repo, location: '/expenses/new');

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Concepto'),
      'Pan',
    );
    await _enterAmount(tester, 'Importe (€)', '10,00');
    for (final name in ['Ana', 'Paula', 'Marcos']) {
      // Same callback a tap runs; the tap itself is not what is under test.
      tester
          .widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, name))
          .onChanged!(true);
      await tester.pump();
    }

    expect(find.text('3,34 €'), findsOneWidget);
    expect(find.text('3,33 €'), findsNWidgets(2));

    await _choosePayer(tester, 'Paula');
    await tester.ensureVisible(find.text('Guardar gasto'));
    await tester.tap(find.text('Guardar gasto'));
    await tester.pumpAndSettle();

    expect(repo.saved.single.shares, const [
      SplitShare('ana', 334),
      SplitShare('paula', 333),
      SplitShare('marcos', 333),
    ]);
    expect(find.text('Gasto guardado.'), findsOneWidget);
  });

  testWidgets('a custom split can only be saved when it matches the total', (
    tester,
  ) async {
    final repo = FakeExpensesRepository();
    await _pump(tester, repo, location: '/expenses/new');

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Concepto'),
      'Luz',
    );
    await _enterAmount(tester, 'Importe (€)', '20,00');
    await tester.ensureVisible(find.text('Personalizado'));
    await tester.tap(find.text('Personalizado'));
    await tester.pump();
    await _enterAmount(tester, 'Paula', '10,00');
    await _enterAmount(tester, 'Ana', '9,99');
    await tester.pump();

    expect(find.text('Faltan 0,01 € por repartir.'), findsOneWidget);
    final save = find.widgetWithText(FilledButton, 'Guardar gasto');
    await tester.ensureVisible(save);
    expect(tester.widget<FilledButton>(save).onPressed, isNull);

    await _enterAmount(tester, 'Ana', '10,00');
    await tester.pump();

    expect(find.text('El reparto cuadra con el total.'), findsOneWidget);
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
  });

  testWidgets('the payer starts empty and must be chosen', (tester) async {
    final repo = FakeExpensesRepository();
    await _pump(tester, repo, location: '/expenses/new');

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Concepto'),
      'Pan',
    );
    await _enterAmount(tester, 'Importe (€)', '10,00');
    tester
        .widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, 'Ana'))
        .onChanged!(true);
    await tester.pump();

    final save = find.text('Guardar gasto');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.text('Elige quién pagó.'), findsOneWidget);
    expect(repo.saved, isEmpty);

    await _choosePayer(tester, 'Marcos');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(repo.saved.single.paidBy, 'marcos');
  });

  testWidgets('a deleted account is not offered for a new expense', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeExpensesRepository(),
      location: '/expenses/new',
      members: [
        ..._members,
        FlatMember(
          userId: 'lucia',
          displayName: 'Cuenta eliminada',
          role: FlatRole.reader,
          joinedAt: DateTime(2026, 9, 1),
          isDeleted: true,
        ),
      ],
    );

    expect(find.widgetWithText(CheckboxListTile, 'Ana'), findsOneWidget);
    expect(find.text('Cuenta eliminada'), findsNothing);

    final payer = find.byKey(const Key('paid-by'));
    await tester.ensureVisible(payer);
    await tester.tap(payer);
    await tester.pumpAndSettle();

    expect(find.text('Marcos'), findsWidgets);
    expect(find.text('Cuenta eliminada'), findsNothing);
  });

  group('statistics', () {
    Future<void> openStats(WidgetTester tester) async {
      await tester.tap(find.text('Estadísticas'));
      await tester.pumpAndSettle();
    }

    testWidgets('show the total, the months, the categories and who paid', (
      tester,
    ) async {
      // Tall enough to build the whole tab without scrolling.
      tester.view
        ..physicalSize = const Size(800, 1800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pump(
        tester,
        FakeExpensesRepository([
          _equal('e1', 'Factura', 9000, ['paula', 'ana', 'marcos']),
          _equal('e2', 'Compra', 2400, ['paula', 'ana']),
        ]),
        location: '/expenses',
      );

      await openStats(tester);
      final stats = find.byType(ExpenseStatsView);
      Finder inStats(String text) =>
          find.descendant(of: stats, matching: find.text(text));

      expect(inStats('Total gastado'), findsOneWidget);
      expect(inStats('2 gastos en 1 mes'), findsOneWidget);
      expect(inStats('Gasto por mes'), findsOneWidget);
      expect(inStats('oct'), findsOneWidget);
      expect(inStats('Por categoría'), findsOneWidget);
      expect(inStats('Facturas'), findsOneWidget);
      expect(inStats('Quién ha pagado'), findsOneWidget);
      expect(inStats('Paula'), findsOneWidget);
      expect(inStats('Ana'), findsOneWidget);
      expect(inStats('Marcos'), findsOneWidget);
      // Hero total, the bills category and Paula, who paid everything.
      expect(inStats(formatCents(11400)), findsNWidgets(3));
      expect(inStats(formatCents(0)), findsNWidgets(2));
    });

    testWidgets('a wide window keeps the tabs and the stats centred', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(1920, 1080)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pump(
        tester,
        FakeExpensesRepository([
          _equal('e1', 'Factura', 9000, ['paula', 'ana', 'marcos']),
        ]),
        location: '/expenses',
      );

      final first = tester.getRect(find.text('Gastos').last);
      final last = tester.getRect(find.text('Estadísticas'));
      expect(last.right - first.left, lessThanOrEqualTo(720));
      expect(((first.left + last.right) / 2 - 960).abs(), lessThan(40));

      await openStats(tester);
      // The charts sit in the same 720 px column, not across the window.
      final category = tester.getRect(find.text('Por categoría'));
      expect(category.left, greaterThanOrEqualTo((1920 - 720) / 2));
    });

    testWidgets('without expenses there is nothing to chart', (tester) async {
      await _pump(tester, FakeExpensesRepository(), location: '/expenses');

      await openStats(tester);

      expect(find.text('Aún no hay gastos que analizar.'), findsOneWidget);
      expect(find.text('Gasto por mes'), findsNothing);
    });
  });
}
