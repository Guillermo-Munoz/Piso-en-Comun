import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/error_view.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/money/money.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/glow.dart';
import '../../../core/widgets/submit_button.dart';
import '../../../l10n/l10n.dart';
import '../../flats/presentation/flats_providers.dart';
import '../domain/expense.dart';
import '../domain/expense_template.dart';
import '../domain/month_plan.dart';
import 'expense_labels.dart';
import 'expenses_providers.dart';
import 'recurring_providers.dart';
import 'split_remaining_text.dart';

/// Preview of a month's recurring expenses: the owner reviews each one,
/// adjusts this month's amount and generates them in one request.
class GenerateMonthScreen extends ConsumerStatefulWidget {
  const GenerateMonthScreen({super.key, required this.flatId, this.now});

  final String flatId;

  /// Today, for tests; the current month is selected by default.
  final DateTime? now;

  @override
  ConsumerState<GenerateMonthScreen> createState() =>
      _GenerateMonthScreenState();
}

class _GenerateMonthScreenState extends ConsumerState<GenerateMonthScreen> {
  late DateTime _month = firstOfMonth(widget.now ?? DateTime.now());
  List<MonthPlanItem>? _items;
  // What [_items] was built from: rebuilt when the month or the data change.
  (DateTime, List<ExpenseTemplate>, Map<String, String>)? _source;
  bool _generating = false;
  String? _error;

  ({String flatId, DateTime month}) get _runsKey =>
      (flatId: widget.flatId, month: _month);

  void _reload() {
    refreshTemplates(ref, widget.flatId);
    ref.invalidate(generatedTemplatesProvider(_runsKey));
    ref.invalidate(flatMembersProvider(widget.flatId));
  }

  List<MonthPlanItem> _planFor(
    List<ExpenseTemplate> templates,
    Map<String, String> generated,
  ) {
    final source = _source;
    if (_items == null ||
        source == null ||
        source.$1 != _month ||
        !identical(source.$2, templates) ||
        !identical(source.$3, generated)) {
      _source = (_month, templates, generated);
      _items = buildMonthPlan(
        templates: templates,
        generated: generated,
        newId: const Uuid().v4,
      );
    }
    return _items!;
  }

  void _update(int index, MonthPlanItem item) =>
      setState(() => _items = [..._items!]..[index] = item);

  void _changeMonth(int delta) => setState(() {
    _month = addMonths(_month, delta);
    _items = null;
    _error = null;
  });

  Future<void> _generate() async {
    final items = _items;
    if (_generating || items == null || !canGenerate(items)) return;
    final month = _month;
    setState(() {
      _generating = true;
      _error = null;
    });
    try {
      final results = await ref
          .read(recurringRepositoryProvider)
          .generateMonth(flatId: widget.flatId, month: month, items: items);
      if (!mounted) return;
      refreshExpenses(ref, widget.flatId);
      ref.invalidate(
        generatedTemplatesProvider((flatId: widget.flatId, month: month)),
      );
      final created = results.where((r) => r.created).length;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.expensesGeneratedCount(created))),
      );
    } catch (error) {
      if (mounted) setState(() => _error = userMessageFor(error));
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = l10n.expensesGenerateMonth;
    final templates = ref.watch(expenseTemplatesProvider(widget.flatId));
    final generated = ref.watch(generatedTemplatesProvider(_runsKey));
    final members = ref.watch(flatMembersProvider(widget.flatId));

    final failed = templates.hasError
        ? templates
        : generated.hasError
        ? generated
        : members.hasError
        ? members
        : null;
    if (failed case AsyncError(:final error)) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ErrorView(error: error, onRetry: _reload),
      );
    }
    final templateList = templates.value;
    final generatedMap = generated.value;
    final memberList = members.value;
    if (templateList == null || generatedMap == null || memberList == null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final names = {for (final m in memberList) m.userId: m.displayName};
    final items = _planFor(templateList, generatedMap);

    return FormPage(
      title: title,
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              tooltip: l10n.expensesPreviousMonth,
              onPressed: _generating ? null : () => _changeMonth(-1),
            ),
            Expanded(
              child: Text(
                planMonthLabel(_month),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              tooltip: l10n.expensesNextMonth,
              onPressed: _generating ? null : () => _changeMonth(1),
            ),
          ],
        ),
        Text(l10n.expensesGenerateIntro),
        if (items.isEmpty)
          Text(l10n.expensesRecurringEmpty)
        else
          for (final (index, item) in items.indexed)
            // Keyed by month: another month's cards start from the templates
            // again and come in like a new list.
            Entrance(
              key: ValueKey('${toDbDate(_month)}-${item.template.id}'),
              index: index,
              child: _ItemCard(
                item: item,
                month: _month,
                names: names,
                enabled: !_generating,
                onChanged: (updated) => _update(index, updated),
              ),
            ),
        if (_error != null) FormErrorText(_error!),
        SubmitButton(
          label: l10n.expensesGenerate,
          submitting: _generating,
          onPressed: canGenerate(items) ? _generate : null,
        ),
      ],
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.item,
    required this.month,
    required this.names,
    required this.enabled,
    required this.onChanged,
  });

  final MonthPlanItem item;
  final DateTime month;
  final Map<String, String> names;
  final bool enabled;
  final ValueChanged<MonthPlanItem> onChanged;

  @override
  Widget build(BuildContext context) {
    final template = item.template;
    final editor = item.editor;
    final payer = names[template.paidBy] ?? '…';
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: item.isAlreadyGenerated || item.included,
              onChanged: item.isAlreadyGenerated || !enabled
                  ? null
                  : (value) => onChanged(item.withIncluded(value ?? false)),
              title: Text(template.title),
              subtitle: Text(
                item.isAlreadyGenerated
                    ? l10n.expensesAlreadyGenerated
                    : l10n.expensesPlanItemSubtitle(
                        payer,
                        formatDate(item.dateFor(month)),
                      ),
              ),
            ),
            if (item.willGenerate) ...[
              TextFormField(
                initialValue: formatCentsForInput(editor.totalCents ?? 0),
                enabled: enabled,
                decoration: InputDecoration(
                  labelText: l10n.expensesMonthAmountLabel,
                  helperText: l10n.expensesTemplateAmount(
                    formatCents(template.amountCents),
                  ),
                  errorText: _amountError(editor.totalCents, l10n),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (text) =>
                    onChanged(item.withAmount(tryParseEurosToCents(text))),
              ),
              const SizedBox(height: 8),
              if (editor.mode == SplitMode.equal)
                for (final share in editor.shares)
                  Row(
                    children: [
                      Expanded(child: Text(names[share.memberId] ?? '…')),
                      Text(
                        formatCents(share.amountCents),
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  )
              else ...[
                for (final memberId in editor.custom.keys)
                  TextFormField(
                    initialValue: switch (editor.custom[memberId]) {
                      final cents? => formatCentsForInput(cents),
                      null => '',
                    },
                    enabled: enabled,
                    decoration: InputDecoration(
                      labelText: names[memberId] ?? '…',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (text) => onChanged(
                      item.withCustomShare(
                        memberId,
                        text.trim().isEmpty ? null : tryParseEurosToCents(text),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                if (editor.remainingCents case final remaining?)
                  SplitRemainingText(remainingCents: remaining),
              ],
            ],
          ],
        ),
      ),
    );
  }

  String? _amountError(int? cents, AppLocalizations l10n) {
    if (cents == null) return l10n.expensesAmountInvalid(expenseAmountExample);
    if (cents <= 0) return l10n.coreErrorInvalidAmount;
    if (cents > maxExpenseCents) {
      return l10n.expensesAmountTooLarge(formatCents(maxExpenseCents));
    }
    return null;
  }
}
