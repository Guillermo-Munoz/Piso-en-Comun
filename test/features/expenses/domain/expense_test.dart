import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/expenses/domain/expense.dart';
import 'package:piso_en_comun/features/expenses/domain/split.dart';

Expense _expense(
  String id, {
  required String paidBy,
  ExpenseCategory category = ExpenseCategory.groceries,
  int amount = 1000,
  DateTime? date,
}) => Expense(
  id: id,
  flatId: 'flat-1',
  createdBy: paidBy,
  paidBy: paidBy,
  title: 'Gasto $id',
  amountCents: amount,
  date: date ?? DateTime(2026, 10, 1),
  category: category,
  splitMode: SplitMode.custom,
  shares: [SplitShare(paidBy, amount)],
);

void main() {
  test('categories map to the database values', () {
    expect(
      ExpenseCategory.parse('cleaning_supplies'),
      ExpenseCategory.cleaningSupplies,
    );
    expect(ExpenseCategory.cleaningSupplies.dbValue, 'cleaning_supplies');
    expect(SplitMode.parse('equal'), SplitMode.equal);
  });

  test('the list can be filtered by category and by payer, newest first', () {
    final expenses = [
      _expense('a', paidBy: 'paula', date: DateTime(2026, 10, 1)),
      _expense(
        'b',
        paidBy: 'ana',
        category: ExpenseCategory.bills,
        date: DateTime(2026, 10, 3),
      ),
      _expense(
        'c',
        paidBy: 'paula',
        category: ExpenseCategory.bills,
        date: DateTime(2026, 10, 2),
      ),
    ];

    expect(filterExpenses(expenses).map((e) => e.id), ['b', 'c', 'a']);
    expect(
      filterExpenses(
        expenses,
        category: ExpenseCategory.bills,
      ).map((e) => e.id),
      ['b', 'c'],
    );
    expect(filterExpenses(expenses, paidBy: 'paula').map((e) => e.id), [
      'c',
      'a',
    ]);
    expect(
      filterExpenses(
        expenses,
        category: ExpenseCategory.bills,
        paidBy: 'paula',
      ).map((e) => e.id),
      ['c'],
    );
  });

  test('an expense feeds the balance calculation', () {
    final record = _expense('a', paidBy: 'paula', amount: 900).toRecord();
    expect(record.paidBy, 'paula');
    expect(record.amountCents, 900);
    expect(record.shares, [const SplitShare('paula', 900)]);
  });
}
