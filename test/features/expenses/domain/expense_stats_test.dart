import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/expenses/domain/expense.dart';
import 'package:piso_en_comun/features/expenses/domain/expense_stats.dart';
import 'package:piso_en_comun/features/expenses/domain/split.dart';

var _ids = 0;

Expense _expense(
  int cents,
  DateTime date, {
  String paidBy = 'ana',
  ExpenseCategory category = ExpenseCategory.other,
}) => Expense(
  id: 'e${_ids++}',
  flatId: 'flat',
  createdBy: paidBy,
  paidBy: paidBy,
  title: 'Gasto',
  amountCents: cents,
  date: date,
  category: category,
  splitMode: SplitMode.equal,
  shares: [SplitShare(paidBy, cents)],
);

void main() {
  const members = ['ana', 'marcos', 'paula'];

  test('totals add every expense', () {
    final stats = computeExpenseStats(
      memberIds: members,
      expenses: [
        _expense(1000, DateTime(2026, 9, 3)),
        _expense(2550, DateTime(2026, 9, 20)),
      ],
    );

    expect(stats.totalCents, 3550);
  });

  test('months run in order from the first to the last expense, '
      'with the empty ones at zero', () {
    final stats = computeExpenseStats(
      memberIds: members,
      expenses: [
        _expense(3000, DateTime(2026, 11, 2)),
        _expense(1000, DateTime(2026, 9, 3)),
        _expense(500, DateTime(2026, 9, 28)),
      ],
    );

    expect(
      [for (final m in stats.months) (m.month, m.cents)],
      [
        (DateTime(2026, 9), 1500),
        (DateTime(2026, 10), 0),
        (DateTime(2026, 11), 3000),
      ],
    );
  });

  test('months cross the new year', () {
    final stats = computeExpenseStats(
      memberIds: members,
      expenses: [
        _expense(100, DateTime(2026, 12, 31)),
        _expense(200, DateTime(2027, 1, 1)),
      ],
    );

    expect(
      [for (final m in stats.months) m.month],
      [DateTime(2026, 12), DateTime(2027, 1)],
    );
  });

  test('categories keep only those with spending, the largest first', () {
    final stats = computeExpenseStats(
      memberIds: members,
      expenses: [
        _expense(1000, DateTime(2026, 9), category: ExpenseCategory.groceries),
        _expense(4000, DateTime(2026, 9), category: ExpenseCategory.bills),
        _expense(500, DateTime(2026, 9), category: ExpenseCategory.groceries),
      ],
    );

    expect(
      [for (final c in stats.categories) (c.category, c.cents)],
      [(ExpenseCategory.bills, 4000), (ExpenseCategory.groceries, 1500)],
    );
  });

  test('equal category totals keep the order of the categories', () {
    final stats = computeExpenseStats(
      memberIds: members,
      expenses: [
        _expense(700, DateTime(2026, 9), category: ExpenseCategory.repairs),
        _expense(700, DateTime(2026, 9), category: ExpenseCategory.bills),
      ],
    );

    expect(
      [for (final c in stats.categories) c.category],
      [ExpenseCategory.bills, ExpenseCategory.repairs],
    );
  });

  test('payers list every member in order, also who paid nothing', () {
    final stats = computeExpenseStats(
      memberIds: members,
      expenses: [
        _expense(1200, DateTime(2026, 9), paidBy: 'paula'),
        _expense(800, DateTime(2026, 9), paidBy: 'ana'),
        _expense(300, DateTime(2026, 10), paidBy: 'paula'),
      ],
    );

    expect(
      [for (final p in stats.payers) (p.memberId, p.cents)],
      [('ana', 800), ('marcos', 0), ('paula', 1500)],
    );
  });

  test('a payer who left the flat still counts, after the members', () {
    final stats = computeExpenseStats(
      memberIds: const ['ana'],
      expenses: [
        _expense(800, DateTime(2026, 9), paidBy: 'ana'),
        _expense(500, DateTime(2026, 9), paidBy: 'lucia'),
      ],
    );

    expect(
      [for (final p in stats.payers) (p.memberId, p.cents)],
      [('ana', 800), ('lucia', 500)],
    );
    expect(stats.totalCents, 1300);
  });

  test('without expenses there are no months or categories', () {
    final stats = computeExpenseStats(memberIds: members, expenses: const []);

    expect(stats.isEmpty, isTrue);
    expect(stats.totalCents, 0);
    expect(stats.months, isEmpty);
    expect(stats.categories, isEmpty);
    expect([for (final p in stats.payers) p.cents], [0, 0, 0]);
  });
}
