import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/expenses/domain/expense.dart';
import 'package:piso_en_comun/features/expenses/domain/split.dart';
import 'package:piso_en_comun/features/expenses/presentation/expense_detail_screen.dart';
import 'package:piso_en_comun/features/expenses/presentation/expense_form_screen.dart';
import 'package:piso_en_comun/features/expenses/presentation/expenses_providers.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/fake_auth_repository.dart';
import '../../flats/fake_flats_repository.dart';
import '../fake_expenses_repository.dart';

final _members = [
  for (final (id, name, role) in [
    ('paula', 'Paula', FlatRole.owner),
    ('ana', 'Ana', FlatRole.editor),
  ])
    FlatMember(
      userId: id,
      displayName: name,
      role: role,
      joinedAt: DateTime(2026, 9, 1),
    ),
];

/// A 1.234,56 € expense registered by Paula and split by amounts.
final _rent = Expense(
  id: 'e1',
  flatId: 'flat-1',
  createdBy: 'paula',
  paidBy: 'paula',
  title: 'Alquiler',
  amountCents: 123456,
  date: DateTime(2026, 10, 1),
  category: ExpenseCategory.bills,
  splitMode: SplitMode.custom,
  shares: const [SplitShare('paula', 61728), SplitShare('ana', 61728)],
);

Future<void> _pump(
  WidgetTester tester,
  FakeExpensesRepository repo, {
  required String location,
  required String userId,
  required FlatRole role,
  List<FlatMember>? members,
}) async {
  final router = GoRouter(
    initialLocation: '/expenses',
    routes: [
      GoRoute(
        path: '/expenses',
        builder: (_, _) => const Scaffold(body: Text('Lista de gastos')),
        routes: [
          GoRoute(
            path: 'e1',
            builder: (_, _) =>
                const ExpenseDetailScreen(flatId: 'flat-1', expenseId: 'e1'),
          ),
          GoRoute(
            path: 'e1/edit',
            builder: (_, _) =>
                const ExpenseFormScreen(flatId: 'flat-1', expenseId: 'e1'),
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
        authRepositoryProvider.overrideWithValue(
          FakeAuthRepository(
            SignedIn(AppUser(id: userId, email: '$userId@test.local')),
          ),
        ),
        flatsRepositoryProvider.overrideWithValue(
          FakeFlatsRepository(
            myFlat: MyFlat(flat: testFlat(), role: role),
            members: members ?? _members,
          ),
        ),
        expensesRepositoryProvider.overrideWithValue(repo),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  router.push(location);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  testWidgets('editing an expense over 1.000 € keeps a valid amount', (
    tester,
  ) async {
    final repo = FakeExpensesRepository([_rent]);
    await _pump(
      tester,
      repo,
      location: '/expenses/e1/edit',
      userId: 'paula',
      role: FlatRole.owner,
    );

    expect(find.widgetWithText(TextFormField, '1234,56'), findsOneWidget);

    final save = find.text('Guardar gasto');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(repo.saved.single.amountCents, 123456);
    expect(repo.saved.single.shares, _rent.shares);
  });

  testWidgets('editing keeps a deleted account already in the expense', (
    tester,
  ) async {
    final repo = FakeExpensesRepository([_rent]);
    await _pump(
      tester,
      repo,
      location: '/expenses/e1/edit',
      userId: 'paula',
      role: FlatRole.owner,
      members: [
        _members.first,
        FlatMember(
          userId: 'ana',
          displayName: 'Cuenta eliminada',
          role: FlatRole.reader,
          joinedAt: DateTime(2026, 9, 1),
          isDeleted: true,
        ),
      ],
    );

    expect(
      find.widgetWithText(TextFormField, 'Cuenta eliminada'),
      findsOneWidget,
    );

    final save = find.text('Guardar gasto');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(repo.saved.single.shares, _rent.shares);
  });

  testWidgets('amounts above 1.000.000 € are explained next to the field', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeExpensesRepository([_rent]),
      location: '/expenses/e1/edit',
      userId: 'paula',
      role: FlatRole.owner,
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, '1234,56'),
      '1000000,01',
    );
    await tester.pump();
    final form = tester.state<FormState>(find.byType(Form));
    form.validate();
    await tester.pump();

    expect(
      find.text('El importe no puede superar 1.000.000,00 €.'),
      findsOneWidget,
    );
  });

  testWidgets('the author sees edit and delete; deleting asks first', (
    tester,
  ) async {
    final repo = FakeExpensesRepository([_rent]);
    await _pump(
      tester,
      repo,
      location: '/expenses/e1',
      userId: 'paula',
      role: FlatRole.owner,
    );

    expect(find.text('Editar'), findsOneWidget);
    await tester.tap(find.text('Eliminar gasto'));
    await tester.pumpAndSettle();
    expect(find.text('¿Eliminar el gasto?'), findsOneWidget);

    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();

    expect(repo.deleted, ['e1']);
    expect(find.text('Lista de gastos'), findsOneWidget);
  });

  testWidgets('an editor cannot edit or delete someone else\'s expense', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeExpensesRepository([_rent]),
      location: '/expenses/e1',
      userId: 'ana',
      role: FlatRole.editor,
    );

    expect(find.text('Alquiler'), findsOneWidget);
    expect(find.text('Editar'), findsNothing);
    expect(find.text('Eliminar gasto'), findsNothing);
  });

  testWidgets('a failed delete is explained and the expense stays', (
    tester,
  ) async {
    final repo = FakeExpensesRepository([_rent])
      ..deleteError = const PostgrestException(
        message: 'flat_archived',
        code: 'P0001',
      );
    await _pump(
      tester,
      repo,
      location: '/expenses/e1',
      userId: 'paula',
      role: FlatRole.owner,
    );

    await tester.tap(find.text('Eliminar gasto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();

    expect(
      find.text('El piso está archivado: solo se puede consultar.'),
      findsOneWidget,
    );
    expect(find.text('Alquiler'), findsOneWidget);
  });

  testWidgets('a missing expense says so', (tester) async {
    await _pump(
      tester,
      FakeExpensesRepository(),
      location: '/expenses/e1',
      userId: 'paula',
      role: FlatRole.owner,
    );

    expect(
      find.text('Este gasto ya no existe o no tienes acceso.'),
      findsOneWidget,
    );
  });
}
