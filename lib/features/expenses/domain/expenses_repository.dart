import 'expense.dart';

abstract interface class ExpensesRepository {
  Future<List<Expense>> fetchExpenses(String flatId);

  /// Creates or updates the expense and its split in one transaction.
  /// Repeating it with the same draft id saves the same expense.
  Future<void> save(ExpenseDraft draft);

  Future<void> delete(String expenseId);
}
