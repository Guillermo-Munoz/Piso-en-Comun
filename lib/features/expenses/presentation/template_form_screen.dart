import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/error_view.dart';
import '../../../core/money/money.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/submit_button.dart';
import '../../../l10n/l10n.dart';
import '../../flats/domain/flat.dart';
import '../../flats/presentation/flats_providers.dart';
import '../domain/expense.dart';
import '../domain/expense_template.dart';
import '../domain/split_editor.dart';
import 'expense_labels.dart';
import 'recurring_providers.dart';
import 'split_remaining_text.dart';

/// Creates a monthly expense template, or edits it when [templateId] is
/// given.
class TemplateFormScreen extends ConsumerWidget {
  const TemplateFormScreen({super.key, required this.flatId, this.templateId});

  final String flatId;
  final String? templateId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(flatMembersProvider(flatId));
    final templates = ref.watch(expenseTemplatesProvider(flatId));
    final l10n = context.l10n;
    final title = templateId == null
        ? l10n.expensesNewTemplate
        : l10n.expensesEditTemplate;

    final failed = members.hasError
        ? members
        : templates.hasError
        ? templates
        : null;
    if (failed case AsyncError(:final error)) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ErrorView(
          error: error,
          onRetry: () {
            refreshTemplates(ref, flatId);
            ref.invalidate(flatMembersProvider(flatId));
          },
        ),
      );
    }
    final memberList = members.value;
    final list = templates.value;
    if (memberList == null || list == null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    ExpenseTemplate? initial;
    if (templateId case final id?) {
      initial = list.where((t) => t.id == id).firstOrNull;
      if (initial == null) {
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: Center(child: Text(l10n.expensesTemplateNotFound)),
        );
      }
    }
    // A deleted account cannot pay or owe anything new. It stays only where
    // the template already includes it, so the owner sees what to change.
    final involved = {
      if (initial != null) ...[
        initial.paidBy,
        for (final share in initial.shares) share.memberId,
      ],
    };
    final selectable = [
      for (final member in memberList)
        if (!member.isDeleted || involved.contains(member.userId)) member,
    ];
    return _TemplateForm(flatId: flatId, members: selectable, initial: initial);
  }
}

class _TemplateForm extends ConsumerStatefulWidget {
  const _TemplateForm({
    required this.flatId,
    required this.members,
    this.initial,
  });

  final String flatId;
  final List<FlatMember> members;
  final ExpenseTemplate? initial;

  @override
  ConsumerState<_TemplateForm> createState() => _TemplateFormState();
}

class _TemplateFormState extends ConsumerState<_TemplateForm> {
  final _formKey = GlobalKey<FormState>();
  // Generated once per form: a double tap or a retry saves the same template.
  late final String _id = widget.initial?.id ?? const Uuid().v4();
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _amount = TextEditingController(
    text: widget.initial == null
        ? ''
        : formatCentsForInput(widget.initial!.amountCents),
  );
  late final Map<String, TextEditingController> _customAmounts = {
    for (final member in widget.members)
      member.userId: TextEditingController(
        text: switch (widget.initial) {
          final template? when template.splitMode == SplitMode.custom =>
            template.shares
                    .where((s) => s.memberId == member.userId)
                    .map((s) => formatCentsForInput(s.amountCents))
                    .firstOrNull ??
                '',
          _ => '',
        },
      ),
  };
  late ExpenseCategory _category =
      widget.initial?.category ?? ExpenseCategory.bills;
  late int? _day = widget.initial?.dayOfMonth;
  late String? _paidBy = widget.initial?.paidBy;
  late SplitEditor _split = _initialSplit();
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.initial != null;

  SplitEditor _initialSplit() {
    final template = widget.initial;
    final editor = SplitEditor(
      mode: template?.splitMode ?? SplitMode.equal,
      totalCents: template?.amountCents,
      custom: {for (final m in widget.members) m.userId: null},
    );
    if (template == null) return editor;
    return switch (template.splitMode) {
      SplitMode.equal => editor.copyWith(
        selected: [for (final share in template.shares) share.memberId],
      ),
      SplitMode.custom => editor.copyWith(
        custom: {
          for (final m in widget.members)
            m.userId: template.shares
                .where((s) => s.memberId == m.userId)
                .map((s) => s.amountCents)
                .firstOrNull,
        },
      ),
    };
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    for (final controller in _customAmounts.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _validateAmount(String? value) {
    final text = (value ?? '').trim();
    final l10n = context.l10n;
    if (text.isEmpty) return l10n.expensesAmountRequired;
    final cents = tryParseEurosToCents(text);
    if (cents == null) return l10n.expensesAmountInvalid(expenseAmountExample);
    if (cents <= 0) return l10n.coreErrorInvalidAmount;
    if (cents > maxExpenseCents) {
      return l10n.expensesAmountTooLarge(formatCents(maxExpenseCents));
    }
    return null;
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate() || !_split.canSave) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final draft = ExpenseTemplateDraft(
      id: _id,
      flatId: widget.flatId,
      title: _title.text,
      amountCents: _split.totalCents!,
      category: _category,
      paidBy: _paidBy!,
      splitMode: _split.mode,
      dayOfMonth: _day!,
      shares: _split.shares,
    );
    try {
      await ref.read(recurringRepositoryProvider).saveTemplate(draft);
      if (!mounted) return;
      refreshTemplates(ref, widget.flatId);
      final messenger = ScaffoldMessenger.of(context);
      context.pop();
      messenger.showSnackBar(
        SnackBar(content: Text(context.l10n.expensesTemplateSaved)),
      );
    } catch (error) {
      if (mounted) setState(() => _error = userMessageFor(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shares = {
      for (final share in _split.shares) share.memberId: share.amountCents,
    };
    final l10n = context.l10n;
    return Form(
      key: _formKey,
      child: FormPage(
        title: _isEditing
            ? l10n.expensesEditTemplate
            : l10n.expensesNewTemplate,
        children: [
          TextFormField(
            controller: _title,
            decoration: InputDecoration(labelText: l10n.expensesConceptLabel),
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            maxLength: 100,
            validator: (value) {
              final text = (value ?? '').trim();
              if (text.isEmpty) return l10n.expensesConceptRequired;
              return null;
            },
          ),
          TextFormField(
            controller: _amount,
            decoration: InputDecoration(
              labelText: l10n.expensesAmountLabel,
              hintText: expenseAmountExample,
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: _validateAmount,
            onChanged: (text) => setState(
              () => _split = _split.copyWith(
                totalCents: () => tryParseEurosToCents(text),
              ),
            ),
          ),
          DropdownButtonFormField<ExpenseCategory>(
            // Long option labels must not widen the form on small screens.
            isExpanded: true,
            initialValue: _category,
            decoration: InputDecoration(labelText: l10n.expensesCategoryLabel),
            items: [
              for (final category in ExpenseCategory.values)
                DropdownMenuItem(
                  value: category,
                  child: Text(expenseCategoryLabel(category, l10n)),
                ),
            ],
            onChanged: (value) => setState(() => _category = value!),
          ),
          DropdownButtonFormField<int>(
            key: const Key('day-of-month'),
            isExpanded: true,
            initialValue: _day,
            decoration: InputDecoration(
              labelText: l10n.expensesDayOfMonthLabel,
              hintText: l10n.expensesDayOfMonthHint,
              helperText: l10n.expensesDayOfMonthHelper,
            ),
            items: [
              for (var day = minTemplateDay; day <= maxTemplateDay; day++)
                DropdownMenuItem(
                  value: day,
                  child: Text(l10n.expensesDayOption(day.toString())),
                ),
            ],
            validator: (value) =>
                value == null ? l10n.expensesDayOfMonthRequired : null,
            onChanged: (value) => setState(() => _day = value),
          ),
          DropdownButtonFormField<String>(
            key: const Key('paid-by'),
            // Long option labels must not widen the form on small screens.
            isExpanded: true,
            initialValue: _paidBy,
            decoration: InputDecoration(
              labelText: l10n.expensesPaidByLabel,
              hintText: l10n.expensesPayerHint,
            ),
            items: [
              for (final member in widget.members)
                DropdownMenuItem(
                  value: member.userId,
                  child: Text(member.displayName),
                ),
            ],
            validator: (value) =>
                value == null ? l10n.expensesPayerRequired : null,
            onChanged: (value) => setState(() => _paidBy = value),
          ),
          // Chips wrap to a new line on narrow screens instead of
          // overflowing like a segmented button would.
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (mode, label) in [
                (SplitMode.equal, l10n.expensesSplitEqual),
                (SplitMode.custom, l10n.expensesSplitCustom),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: _split.mode == mode,
                  onSelected: (_) =>
                      setState(() => _split = _split.copyWith(mode: mode)),
                ),
            ],
          ),
          if (_split.mode == SplitMode.equal) ...[
            Text(l10n.expensesSplitEqualHint),
            for (final member in widget.members)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _split.selected.contains(member.userId),
                title: Text(member.displayName),
                secondary: shares[member.userId] == null
                    ? null
                    : Text(formatCents(shares[member.userId]!)),
                onChanged: (_) =>
                    setState(() => _split = _split.toggle(member.userId)),
              ),
          ] else ...[
            Text(l10n.expensesSplitCustomHint),
            for (final member in widget.members)
              TextFormField(
                controller: _customAmounts[member.userId],
                decoration: InputDecoration(labelText: member.displayName),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  final text = (value ?? '').trim();
                  if (text.isEmpty) return null;
                  return tryParseEurosToCents(text) == null
                      ? l10n.expensesAmountInvalid(expenseAmountExample)
                      : null;
                },
                onChanged: (text) => setState(
                  () => _split = _split.withCustomAmount(
                    member.userId,
                    text.trim().isEmpty ? null : tryParseEurosToCents(text),
                  ),
                ),
              ),
            if (_split.remainingCents case final remaining?)
              SplitRemainingText(remainingCents: remaining),
          ],
          if (_error != null) FormErrorText(_error!),
          SubmitButton(
            label: l10n.expensesSaveTemplate,
            submitting: _saving,
            // The form only saves when the split adds up to the total.
            onPressed: _split.canSave ? _save : null,
          ),
        ],
      ),
    );
  }
}
