import 'dart:async';

import 'package:piso_en_comun/features/expenses/domain/expense_template.dart';
import 'package:piso_en_comun/features/expenses/domain/month_plan.dart';
import 'package:piso_en_comun/features/expenses/domain/recurring_repository.dart';

class GenerateCall {
  const GenerateCall(this.flatId, this.month, this.items);

  final String flatId;
  final DateTime month;

  /// The `p_items` the real repository would send.
  final List<Map<String, Object>> items;
}

class FakeRecurringRepository implements RecurringRepository {
  FakeRecurringRepository({List<ExpenseTemplate>? templates, this.generated})
    : templates = templates ?? [];

  List<ExpenseTemplate> templates;

  /// Month (first day) -> template id -> expense id.
  Map<DateTime, Map<String, String>>? generated;
  final saved = <ExpenseTemplateDraft>[];
  final deleted = <String>[];
  final generateCalls = <GenerateCall>[];
  Completer<void>? generateCompleter;
  Object? generateError;

  @override
  Future<List<ExpenseTemplate>> fetchTemplates(String flatId) async =>
      List.of(templates);

  @override
  Future<Map<String, String>> fetchGeneratedTemplateIds(
    String flatId,
    DateTime month,
  ) async => Map.of(generated?[month] ?? const {});

  @override
  Future<void> saveTemplate(ExpenseTemplateDraft draft) async {
    saved.add(draft);
  }

  @override
  Future<void> deleteTemplate(String templateId) async {
    deleted.add(templateId);
  }

  @override
  Future<List<GenerationResult>> generateMonth({
    required String flatId,
    required DateTime month,
    required List<MonthPlanItem> items,
  }) async {
    final rpcItems = toRpcItems(items);
    generateCalls.add(GenerateCall(flatId, month, rpcItems));
    await generateCompleter?.future;
    if (generateError case final error?) throw error;
    final runs = (generated ??= {}).putIfAbsent(month, () => {});
    return [
      for (final item in rpcItems)
        () {
          final templateId = item['template_id']! as String;
          final existing = runs[templateId];
          runs[templateId] = existing ?? item['expense_id']! as String;
          return GenerationResult(
            templateId: templateId,
            expenseId: runs[templateId]!,
            created: existing == null,
          );
        }(),
    ];
  }
}
