/// Spending statistics of a flat: by month, by category and by who paid.
/// Pure Dart, so the statistics tab and the tests share the same rules.
library;

import 'expense.dart';

class MonthTotal {
  const MonthTotal(this.month, this.cents);

  /// The first day of the month.
  final DateTime month;
  final int cents;
}

class CategoryTotal {
  const CategoryTotal(this.category, this.cents);

  final ExpenseCategory category;
  final int cents;
}

class PayerTotal {
  const PayerTotal(this.memberId, this.cents);

  final String memberId;
  final int cents;
}

class ExpenseStats {
  const ExpenseStats({
    required this.totalCents,
    required this.months,
    required this.categories,
    required this.payers,
  });

  final int totalCents;

  /// Every month from the first expense to the last, in order. Months
  /// without expenses are kept at zero, so a chart shows the gaps.
  final List<MonthTotal> months;

  /// Only categories with spending, the largest first.
  final List<CategoryTotal> categories;

  /// What each member paid, in the order of the member list. Someone who
  /// paid but is no longer a member comes after them, so totals still add up.
  final List<PayerTotal> payers;

  bool get isEmpty => months.isEmpty;
}

ExpenseStats computeExpenseStats({
  required List<String> memberIds,
  required List<Expense> expenses,
}) {
  var total = 0;
  final byMonth = <DateTime, int>{};
  final byCategory = <ExpenseCategory, int>{};
  final byPayer = {for (final id in memberIds) id: 0};

  for (final expense in expenses) {
    total += expense.amountCents;
    final month = DateTime(expense.date.year, expense.date.month);
    byMonth[month] = (byMonth[month] ?? 0) + expense.amountCents;
    byCategory[expense.category] =
        (byCategory[expense.category] ?? 0) + expense.amountCents;
    byPayer[expense.paidBy] =
        (byPayer[expense.paidBy] ?? 0) + expense.amountCents;
  }

  final months = <MonthTotal>[];
  if (byMonth.isNotEmpty) {
    final sorted = byMonth.keys.toList()..sort();
    for (
      var month = sorted.first;
      !month.isAfter(sorted.last);
      month = DateTime(month.year, month.month + 1)
    ) {
      months.add(MonthTotal(month, byMonth[month] ?? 0));
    }
  }

  final categories =
      [
        for (final category in ExpenseCategory.values)
          if (byCategory[category] case final cents? when cents > 0)
            CategoryTotal(category, cents),
      ]..sort((a, b) {
        // Equal totals keep the order of the categories.
        final byCents = b.cents.compareTo(a.cents);
        return byCents != 0 ? byCents : a.category.index - b.category.index;
      });

  return ExpenseStats(
    totalCents: total,
    months: months,
    categories: categories,
    payers: [
      for (final MapEntry(:key, :value) in byPayer.entries)
        PayerTotal(key, value),
    ],
  );
}
