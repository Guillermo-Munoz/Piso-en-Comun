import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatting/dates.dart';
import '../domain/expense_template.dart';
import '../domain/month_plan.dart';
import '../domain/recurring_repository.dart';

class SupabaseRecurringRepository implements RecurringRepository {
  SupabaseRecurringRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<ExpenseTemplate>> fetchTemplates(String flatId) async {
    final rows = await _client
        .from('expense_templates')
        .select(
          'id, flat_id, title, amount_cents, category, paid_by, split_mode, '
          'day_of_month, expense_template_splits(user_id, amount_cents, position)',
        )
        .eq('flat_id', flatId)
        .order('title');
    return [for (final row in rows) ExpenseTemplate.fromRow(row)];
  }

  @override
  Future<Map<String, String>> fetchGeneratedTemplateIds(
    String flatId,
    DateTime month,
  ) async {
    final rows = await _client
        .from('expense_template_runs')
        .select('template_id, expense_id')
        .eq('flat_id', flatId)
        .eq('month', toDbDate(firstOfMonth(month)));
    return {
      for (final row in rows)
        row['template_id'] as String: row['expense_id'] as String,
    };
  }

  @override
  Future<void> saveTemplate(ExpenseTemplateDraft draft) => _client.rpc(
    'save_expense_template',
    params: {
      'p_id': draft.id,
      'p_flat_id': draft.flatId,
      'p_title': draft.title.trim(),
      'p_amount_cents': draft.amountCents,
      'p_category': draft.category.dbValue,
      'p_paid_by': draft.paidBy,
      'p_split_mode': draft.splitMode.dbValue,
      'p_day_of_month': draft.dayOfMonth,
      'p_splits': [
        for (final share in draft.shares)
          {'user_id': share.memberId, 'amount_cents': share.amountCents},
      ],
    },
  );

  @override
  Future<void> deleteTemplate(String templateId) =>
      _client.rpc('delete_expense_template', params: {'p_id': templateId});

  @override
  Future<List<GenerationResult>> generateMonth({
    required String flatId,
    required DateTime month,
    required List<MonthPlanItem> items,
  }) async {
    final rows = await _client.rpc<List<dynamic>>(
      'generate_month_expenses',
      params: {
        'p_flat_id': flatId,
        'p_month': toDbDate(firstOfMonth(month)),
        'p_items': toRpcItems(items),
      },
    );
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        GenerationResult(
          templateId: row['template_id'] as String,
          expenseId: row['expense_id'] as String,
          created: row['created'] as bool,
        ),
    ];
  }
}
