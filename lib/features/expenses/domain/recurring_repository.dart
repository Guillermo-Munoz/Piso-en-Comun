import 'expense_template.dart';
import 'month_plan.dart';

/// Outcome of one template in a month generation: [created] is false when
/// the month was already generated and [expenseId] is the existing expense.
class GenerationResult {
  const GenerationResult({
    required this.templateId,
    required this.expenseId,
    required this.created,
  });

  final String templateId;
  final String expenseId;
  final bool created;
}

abstract interface class RecurringRepository {
  /// Templates of the flat ordered by title, shares in selection order.
  Future<List<ExpenseTemplate>> fetchTemplates(String flatId);

  /// Template id -> expense id of the templates already generated for
  /// [month] (first day of the month).
  Future<Map<String, String>> fetchGeneratedTemplateIds(
    String flatId,
    DateTime month,
  );

  /// Creates or updates the template and its split in one transaction.
  Future<void> saveTemplate(ExpenseTemplateDraft draft);

  /// The expenses already generated from it stay.
  Future<void> deleteTemplate(String templateId);

  /// Generates the ticked, not yet generated [items] of [month] in one
  /// all-or-nothing request.
  Future<List<GenerationResult>> generateMonth({
    required String flatId,
    required DateTime month,
    required List<MonthPlanItem> items,
  });
}
