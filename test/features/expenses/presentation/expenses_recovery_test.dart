import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/expenses/domain/expense.dart';
import 'package:piso_en_comun/features/expenses/domain/split.dart';
import 'package:piso_en_comun/features/expenses/presentation/expenses_providers.dart';
import 'package:piso_en_comun/features/expenses/presentation/expenses_screen.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';

import '../../auth/fake_auth_repository.dart';
import '../../flats/fake_flats_repository.dart';
import '../fake_expenses_repository.dart';

/// Fails the next [failures] fetches, like a lost connection.
class _FlakyExpensesRepository extends FakeExpensesRepository {
  _FlakyExpensesRepository(super.expenses);

  int failures = 0;

  @override
  Future<List<Expense>> fetchExpenses(String flatId) async {
    if (failures > 0) {
      failures--;
      throw StateError('offline');
    }
    return super.fetchExpenses(flatId);
  }
}

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  testWidgets('expenses retry after a connection error and say so once', (
    tester,
  ) async {
    final repo = _FlakyExpensesRepository([
      Expense(
        id: 'e1',
        flatId: 'flat-1',
        createdBy: 'paula',
        paidBy: 'paula',
        title: 'Luz',
        amountCents: 3000,
        date: DateTime(2026, 10, 2),
        category: ExpenseCategory.bills,
        splitMode: SplitMode.equal,
        shares: splitEqually(totalCents: 3000, participantIds: ['paula']),
      ),
    ])..failures = 1;
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          authRepositoryProvider.overrideWithValue(
            FakeAuthRepository(
              const SignedIn(AppUser(id: 'paula', email: 'paula@test.local')),
            ),
          ),
          flatsRepositoryProvider.overrideWithValue(
            FakeFlatsRepository(
              myFlat: MyFlat(flat: testFlat(), role: FlatRole.owner),
              members: [
                FlatMember(
                  userId: 'paula',
                  displayName: 'Paula',
                  role: FlatRole.owner,
                  joinedAt: DateTime(2026, 9, 1),
                ),
              ],
            ),
          ),
          expensesRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(home: ExpensesScreen(flatId: 'flat-1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.text('Luz'), findsNothing);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('Luz'), findsOneWidget);
    // The screen is covered once, not once per tab.
    expect(
      find.text('Conexión recuperada: gastos actualizados.'),
      findsOneWidget,
    );
  });
}
