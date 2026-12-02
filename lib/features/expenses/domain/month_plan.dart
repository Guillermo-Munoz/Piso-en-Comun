/// The month preview of the recurring expenses: one item per template, with
/// the amount and split of that month only. Pure Dart, so the rules are
/// tested without starting the UI.
library;

import 'expense.dart';
import 'expense_template.dart';
import 'split_editor.dart';

DateTime firstOfMonth(DateTime date) => DateTime(date.year, date.month);

/// The first day of the month [delta] months away from [month].
DateTime addMonths(DateTime month, int delta) =>
    DateTime(month.year, month.month + delta);

const _monthNames = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

/// "diciembre de 2026"
String monthLabel(DateTime month) =>
    '${_monthNames[month.month - 1]} de ${month.year}';

/// One template in the month preview.
class MonthPlanItem {
  const MonthPlanItem({
    required this.template,
    required this.expenseId,
    required this.editor,
    required this.included,
    this.generatedExpenseId,
  });

  /// Seeds the editor from the template: same mode, same participants in
  /// the same order and, for a custom split, the template shares.
  factory MonthPlanItem.fromTemplate(
    ExpenseTemplate template, {
    required String expenseId,
    String? generatedExpenseId,
  }) => MonthPlanItem(
    template: template,
    expenseId: expenseId,
    generatedExpenseId: generatedExpenseId,
    included: generatedExpenseId == null,
    editor: SplitEditor(
      mode: template.splitMode,
      totalCents: template.amountCents,
      selected: [for (final share in template.shares) share.memberId],
      custom: {
        for (final share in template.shares) share.memberId: share.amountCents,
      },
    ),
  );

  final ExpenseTemplate template;

  /// Id of the expense to create, generated once: a repeated request
  /// cannot create a second expense.
  final String expenseId;

  /// This month's amount and split; the template is never modified.
  final SplitEditor editor;
  final bool included;

  /// The expense already generated for this month, if any.
  final String? generatedExpenseId;

  bool get isAlreadyGenerated => generatedExpenseId != null;

  bool get willGenerate => included && !isAlreadyGenerated;

  DateTime dateFor(DateTime month) =>
      DateTime(month.year, month.month, template.dayOfMonth);

  MonthPlanItem _copyWith({SplitEditor? editor, bool? included}) =>
      MonthPlanItem(
        template: template,
        expenseId: expenseId,
        generatedExpenseId: generatedExpenseId,
        editor: editor ?? this.editor,
        included: included ?? this.included,
      );

  /// This month's amount, null while the field is empty or invalid. An equal
  /// split is recomputed; a custom split keeps its shares until they are
  /// edited to add up to the new amount.
  MonthPlanItem withAmount(int? cents) =>
      _copyWith(editor: editor.copyWith(totalCents: () => cents));

  MonthPlanItem withCustomShare(String memberId, int? cents) =>
      _copyWith(editor: editor.withCustomAmount(memberId, cents));

  MonthPlanItem withIncluded(bool included) => _copyWith(included: included);

  bool get isValid =>
      editor.canSave && (editor.totalCents ?? 0) <= maxExpenseCents;
}

/// The preview of a month: [generated] maps template ids to the expense
/// already generated for that month.
List<MonthPlanItem> buildMonthPlan({
  required List<ExpenseTemplate> templates,
  required Map<String, String> generated,
  required String Function() newId,
}) => [
  for (final template in templates)
    MonthPlanItem.fromTemplate(
      template,
      expenseId: newId(),
      generatedExpenseId: generated[template.id],
    ),
];

/// At least one ticked template still to generate, and every ticked one
/// with a valid amount and split.
bool canGenerate(List<MonthPlanItem> items) {
  final pending = items.where((item) => item.willGenerate);
  return pending.isNotEmpty && pending.every((item) => item.isValid);
}

/// `p_items` of `generate_month_expenses`: the ticked templates not yet
/// generated, with this month's amount and split in selection order.
List<Map<String, Object>> toRpcItems(List<MonthPlanItem> items) => [
  for (final item in items)
    if (item.willGenerate)
      {
        'template_id': item.template.id,
        'expense_id': item.expenseId,
        'amount_cents': item.editor.totalCents!,
        'splits': [
          for (final share in item.editor.shares)
            {'user_id': share.memberId, 'amount_cents': share.amountCents},
        ],
      },
];
