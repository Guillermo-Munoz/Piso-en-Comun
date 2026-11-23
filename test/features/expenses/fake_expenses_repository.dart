import 'dart:async';

import 'package:piso_en_comun/features/expenses/domain/expense.dart';
import 'package:piso_en_comun/features/expenses/domain/expenses_repository.dart';

class FakeExpensesRepository implements ExpensesRepository {
  FakeExpensesRepository([List<Expense>? expenses]) : expenses = expenses ?? [];

  List<Expense> expenses;
  final saved = <ExpenseDraft>[];
  final deleted = <String>[];
  Object? saveError;
  Object? deleteError;
  Completer<void>? saveCompleter;
  int saveCalls = 0;

  @override
  Future<List<Expense>> fetchExpenses(String flatId) async => List.of(expenses);

  @override
  Future<void> save(ExpenseDraft draft) async {
    saveCalls++;
    await saveCompleter?.future;
    if (saveError case final error?) throw error;
    saved.add(draft);
  }

  @override
  Future<void> delete(String expenseId) async {
    if (deleteError case final error?) throw error;
    deleted.add(expenseId);
  }
}
