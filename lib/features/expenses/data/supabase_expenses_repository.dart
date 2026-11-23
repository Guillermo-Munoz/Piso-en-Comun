import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatting/dates.dart';
import '../domain/expense.dart';
import '../domain/expenses_repository.dart';
import '../domain/split.dart';

class SupabaseExpensesRepository implements ExpensesRepository {
  SupabaseExpensesRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<Expense>> fetchExpenses(String flatId) async {
    final rows = await _client
        .from('expenses')
        .select(
          'id, flat_id, created_by, paid_by, title, amount_cents, date, '
          'category, split_mode, expense_splits(user_id, amount_cents, position)',
        )
        .eq('flat_id', flatId)
        .order('date', ascending: false);
    return [for (final row in rows) _fromRow(row)];
  }

  @override
  Future<void> save(ExpenseDraft draft) => _client.rpc(
    'save_expense',
    params: {
      'p_id': draft.id,
      'p_flat_id': draft.flatId,
      'p_title': draft.title.trim(),
      'p_amount_cents': draft.amountCents,
      'p_date': toDbDate(draft.date),
      'p_category': draft.category.dbValue,
      'p_paid_by': draft.paidBy,
      'p_split_mode': draft.splitMode.dbValue,
      'p_splits': [
        for (final share in draft.shares)
          {'user_id': share.memberId, 'amount_cents': share.amountCents},
      ],
    },
  );

  @override
  Future<void> delete(String expenseId) =>
      _client.rpc('delete_expense', params: {'p_id': expenseId});

  Expense _fromRow(Map<String, dynamic> row) {
    final splits = [...(row['expense_splits'] as List<dynamic>)]
      ..sort(
        (a, b) => ((a as Map)['position'] as int).compareTo(
          (b as Map)['position'] as int,
        ),
      );
    return Expense(
      id: row['id'] as String,
      flatId: row['flat_id'] as String,
      createdBy: row['created_by'] as String,
      paidBy: row['paid_by'] as String,
      title: row['title'] as String,
      amountCents: row['amount_cents'] as int,
      date: parseDbDate(row['date'] as String),
      category: ExpenseCategory.parse(row['category'] as String),
      splitMode: SplitMode.parse(row['split_mode'] as String),
      shares: [
        for (final split in splits.cast<Map<String, dynamic>>())
          SplitShare(split['user_id'] as String, split['amount_cents'] as int),
      ],
    );
  }
}
