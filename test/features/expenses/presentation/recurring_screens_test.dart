import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/core/money/money.dart';
import 'package:piso_en_comun/core/widgets/submit_button.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/expenses/domain/expense.dart';
import 'package:piso_en_comun/features/expenses/domain/expense_template.dart';
import 'package:piso_en_comun/features/expenses/domain/split.dart';
import 'package:piso_en_comun/features/expenses/presentation/expenses_providers.dart';
import 'package:piso_en_comun/features/expenses/presentation/expenses_screen.dart';
import 'package:piso_en_comun/features/expenses/presentation/generate_month_screen.dart';
import 'package:piso_en_comun/features/expenses/presentation/recurring_expenses_screen.dart';
import 'package:piso_en_comun/features/expenses/presentation/recurring_providers.dart';
import 'package:piso_en_comun/features/expenses/presentation/template_form_screen.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';

import '../../auth/fake_auth_repository.dart';
import '../../flats/fake_flats_repository.dart';
import '../fake_expenses_repository.dart';
import '../fake_recurring_repository.dart';

const _paula = SignedIn(AppUser(id: 'paula', email: 'paula@test.local'));
const _base = '/flats/flat-1/expenses';
final _december = DateTime(2026, 12);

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

ExpenseTemplate _template({
  String id = 'internet',
  String title = 'Internet',
  int amount = 9000,
  SplitMode mode = SplitMode.equal,
  List<SplitShare>? shares,
}) => ExpenseTemplate(
  id: id,
  flatId: 'flat-1',
  title: title,
  amountCents: amount,
  category: ExpenseCategory.bills,
  paidBy: 'paula',
  splitMode: mode,
  dayOfMonth: 5,
  shares:
      shares ??
      splitEqually(
        totalCents: amount,
        participantIds: ['ana', 'paula', 'marcos'],
      ),
);

Future<void> _pump(
  WidgetTester tester,
  FakeRecurringRepository recurring, {
  required String location,
  FlatRole role = FlatRole.owner,
  bool archived = false,
}) async {
  final router = GoRouter(
    initialLocation: _base,
    routes: [
      GoRoute(
        path: '/flats/:flatId/expenses',
        builder: (_, _) => const ExpensesScreen(flatId: 'flat-1'),
        routes: [
          GoRoute(
            path: 'recurring',
            builder: (_, _) => const RecurringExpensesScreen(flatId: 'flat-1'),
            routes: [
              GoRoute(
                path: 'new',
                builder: (_, _) => const TemplateFormScreen(flatId: 'flat-1'),
              ),
              GoRoute(
                path: 'generate',
                builder: (_, _) => GenerateMonthScreen(
                  flatId: 'flat-1',
                  now: DateTime(2026, 12, 2),
                ),
              ),
              GoRoute(
                path: ':templateId/edit',
                builder: (_, state) => TemplateFormScreen(
                  flatId: 'flat-1',
                  templateId: state.pathParameters['templateId'],
                ),
              ),
            ],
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
            myFlat: MyFlat(
              flat: testFlat(archived: archived),
              role: role,
            ),
            members: _members,
          ),
        ),
        expensesRepositoryProvider.overrideWithValue(FakeExpensesRepository()),
        recurringRepositoryProvider.overrideWithValue(recurring),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  if (location != _base) router.push(location);
  await tester.pumpAndSettle();
}

Future<void> _choose(WidgetTester tester, Key key, String option) async {
  final field = find.byKey(key);
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

FilledButton _button(WidgetTester tester, String label) =>
    tester.widget<FilledButton>(find.widgetWithText(FilledButton, label));

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  group('entry point', () {
    testWidgets('the owner of an active flat sees it and opens the list', (
      tester,
    ) async {
      await _pump(
        tester,
        FakeRecurringRepository(templates: [_template()]),
        location: _base,
      );

      await tester.tap(find.byTooltip('Gastos recurrentes'));
      await tester.pumpAndSettle();

      expect(find.text('Gastos recurrentes'), findsOneWidget);
      expect(find.text('Internet'), findsOneWidget);
      expect(find.text('Día 5 de cada mes · Paga Paula'), findsOneWidget);
      expect(find.text(formatCents(9000)), findsOneWidget);
    });

    for (final (role, archived) in [
      (FlatRole.editor, false),
      (FlatRole.reader, false),
      (FlatRole.owner, true),
    ]) {
      testWidgets('hidden for $role${archived ? ' of an archived flat' : ''}', (
        tester,
      ) async {
        await _pump(
          tester,
          FakeRecurringRepository(),
          location: _base,
          role: role,
          archived: archived,
        );
        expect(find.byTooltip('Gastos recurrentes'), findsNothing);
      });
    }
  });

  testWidgets('an empty list explains there are no templates yet', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeRecurringRepository(),
      location: '$_base/recurring',
    );
    expect(find.text('Aún no hay gastos recurrentes.'), findsOneWidget);
    expect(find.text('Nueva plantilla'), findsOneWidget);
  });

  testWidgets('deleting a template asks for confirmation first', (
    tester,
  ) async {
    final repo = FakeRecurringRepository(templates: [_template()]);
    await _pump(tester, repo, location: '$_base/recurring');

    await tester.tap(find.byTooltip('Eliminar plantilla'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(repo.deleted, isEmpty);

    await tester.tap(find.byTooltip('Eliminar plantilla'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(repo.deleted, ['internet']);
  });

  testWidgets('the template form saves the typed template', (tester) async {
    final repo = FakeRecurringRepository();
    await _pump(tester, repo, location: '$_base/recurring/new');

    await tester.enterText(_field('Concepto'), 'Internet');
    await tester.enterText(_field('Importe (€)'), '30,01');
    await _choose(tester, const Key('day-of-month'), 'Día 5');
    await _choose(tester, const Key('paid-by'), 'Paula');
    for (final name in ['Ana', 'Paula']) {
      tester
          .widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, name))
          .onChanged!(true);
      await tester.pump();
    }
    await tester.ensureVisible(find.text('Guardar plantilla'));
    await tester.tap(find.text('Guardar plantilla'));
    await tester.pumpAndSettle();

    final draft = repo.saved.single;
    expect(draft.flatId, 'flat-1');
    expect(draft.title, 'Internet');
    expect(draft.amountCents, 3001);
    expect(draft.category, ExpenseCategory.bills);
    expect(draft.paidBy, 'paula');
    expect(draft.splitMode, SplitMode.equal);
    expect(draft.dayOfMonth, 5);
    expect(draft.shares, const [
      SplitShare('ana', 1501),
      SplitShare('paula', 1500),
    ]);
    expect(find.text('Plantilla guardada.'), findsOneWidget);
  });

  group('generating a month', () {
    testWidgets('sends the adjusted amount of the month', (tester) async {
      final repo = FakeRecurringRepository(templates: [_template()]);
      await _pump(tester, repo, location: '$_base/recurring/generate');

      expect(find.text('diciembre de 2026'), findsOneWidget);
      expect(
        find.textContaining('El importe de la plantilla no cambia.'),
        findsOneWidget,
      );
      expect(find.text(formatCents(3000)), findsNWidgets(3));

      await tester.enterText(_field('Importe de este mes'), '95,00');
      await tester.pump();
      expect(find.text(formatCents(3167)), findsNWidgets(2));
      expect(find.text(formatCents(3166)), findsOneWidget);

      await tester.ensureVisible(find.text('Generar gastos'));
      await tester.tap(find.text('Generar gastos'));
      await tester.pumpAndSettle();

      final call = repo.generateCalls.single;
      expect(call.month, _december);
      expect(call.items.single['amount_cents'], 9500);
      expect(call.items.single['splits'], [
        {'user_id': 'ana', 'amount_cents': 3167},
        {'user_id': 'paula', 'amount_cents': 3167},
        {'user_id': 'marcos', 'amount_cents': 3166},
      ]);
      expect(repo.templates.single.amountCents, 9000);
      expect(find.text('Se generó 1 gasto.'), findsOneWidget);
      expect(find.text('Ya generado este mes'), findsOneWidget);
    });

    testWidgets('a custom split must add up before generating', (tester) async {
      final repo = FakeRecurringRepository(
        templates: [
          _template(
            mode: SplitMode.custom,
            shares: const [SplitShare('paula', 6000), SplitShare('ana', 3000)],
          ),
        ],
      );
      await _pump(tester, repo, location: '$_base/recurring/generate');
      expect(_button(tester, 'Generar gastos').onPressed, isNotNull);

      await tester.enterText(_field('Importe de este mes'), '96,00');
      await tester.pump();
      expect(
        find.text('Faltan ${formatCents(600)} por repartir.'),
        findsOneWidget,
      );
      expect(_button(tester, 'Generar gastos').onPressed, isNull);

      await tester.enterText(_field('Ana'), '36,00');
      await tester.pump();
      expect(find.text('El reparto cuadra con el total.'), findsOneWidget);
      expect(_button(tester, 'Generar gastos').onPressed, isNotNull);

      await tester.ensureVisible(find.text('Generar gastos'));
      await tester.tap(find.text('Generar gastos'));
      await tester.pumpAndSettle();
      expect(repo.generateCalls.single.items.single['splits'], [
        {'user_id': 'paula', 'amount_cents': 6000},
        {'user_id': 'ana', 'amount_cents': 3600},
      ]);
    });

    testWidgets('a double tap generates once', (tester) async {
      final repo = FakeRecurringRepository(templates: [_template()])
        ..generateCompleter = Completer<void>();
      await _pump(tester, repo, location: '$_base/recurring/generate');

      final button = find.byType(SubmitButton);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump();
      await tester.tap(button, warnIfMissed: false);
      await tester.pump();
      expect(repo.generateCalls, hasLength(1));

      repo.generateCompleter!.complete();
      await tester.pumpAndSettle();
      expect(repo.generateCalls, hasLength(1));
    });

    testWidgets('an already generated template is shown and not sent again', (
      tester,
    ) async {
      final repo = FakeRecurringRepository(
        templates: [
          _template(id: 'rent', title: 'Alquiler'),
          _template(),
        ],
        generated: {
          _december: {'rent': 'old-expense'},
        },
      );
      await _pump(tester, repo, location: '$_base/recurring/generate');

      expect(find.text('Ya generado este mes'), findsOneWidget);
      final rent = tester.widget<CheckboxListTile>(
        find.widgetWithText(CheckboxListTile, 'Alquiler'),
      );
      expect(rent.onChanged, isNull);

      await tester.ensureVisible(find.text('Generar gastos'));
      await tester.tap(find.text('Generar gastos'));
      await tester.pumpAndSettle();
      expect(
        [
          for (final item in repo.generateCalls.single.items)
            item['template_id'],
        ],
        ['internet'],
      );
    });

    testWidgets('the next month starts again from the template amount', (
      tester,
    ) async {
      final repo = FakeRecurringRepository(templates: [_template()]);
      await _pump(tester, repo, location: '$_base/recurring/generate');

      await tester.enterText(_field('Importe de este mes'), '95,00');
      await tester.pump();
      await tester.tap(find.byTooltip('Mes siguiente'));
      await tester.pumpAndSettle();

      expect(find.text('enero de 2027'), findsOneWidget);
      expect(find.text(formatCents(3000)), findsNWidgets(3));
    });
  });
}
