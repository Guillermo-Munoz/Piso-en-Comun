import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme.dart';
import '../../../core/errors/error_view.dart';
import '../../../core/money/money.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/submit_button.dart';
import '../../flats/domain/flat.dart';
import '../../flats/presentation/flats_providers.dart';
import '../domain/expense.dart';
import '../domain/split_editor.dart';
import 'expense_labels.dart';
import 'expenses_providers.dart';

/// Creates an expense, or edits it when [expenseId] is given.
class ExpenseFormScreen extends ConsumerWidget {
  const ExpenseFormScreen({super.key, required this.flatId, this.expenseId});

  final String flatId;
  final String? expenseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(flatMembersProvider(flatId));
    final expenses = ref.watch(expensesProvider(flatId));
    final title = expenseId == null ? 'Nuevo gasto' : 'Editar gasto';

    final failed = members.hasError
        ? members
        : expenses.hasError
        ? expenses
        : null;
    if (failed case AsyncError(:final error)) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ErrorView(
          error: error,
          onRetry: () => refreshExpenses(ref, flatId),
        ),
      );
    }
    final memberList = members.value;
    final list = expenses.value;
    if (memberList == null || list == null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    Expense? initial;
    if (expenseId case final id?) {
      initial = list.where((e) => e.id == id).firstOrNull;
      if (initial == null) {
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: const Center(
            child: Text('Este gasto ya no existe o no tienes acceso.'),
          ),
        );
      }
    }
    // A deleted account cannot pay or owe anything new. It stays only where
    // an existing expense already includes it, so editing keeps the balance.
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
    return _ExpenseForm(flatId: flatId, members: selectable, initial: initial);
  }
}

class _ExpenseForm extends ConsumerStatefulWidget {
  const _ExpenseForm({
    required this.flatId,
    required this.members,
    this.initial,
  });

  final String flatId;
  final List<FlatMember> members;
  final Expense? initial;

  @override
  ConsumerState<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends ConsumerState<_ExpenseForm> {
  final _formKey = GlobalKey<FormState>();
  // Generated once per form: a double tap or a retry saves the same expense.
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
          final expense? when expense.splitMode == SplitMode.custom =>
            expense.shares
                    .where((s) => s.memberId == member.userId)
                    .map((s) => formatCentsForInput(s.amountCents))
                    .firstOrNull ??
                '',
          _ => '',
        },
      ),
  };
  late DateTime? _date = widget.initial?.date ?? DateTime.now();
  late ExpenseCategory _category =
      widget.initial?.category ?? ExpenseCategory.other;
  // A new expense starts with no payer: choosing it is deliberate, since
  // who registers an expense is often not who paid it.
  late String? _paidBy = widget.initial?.paidBy;
  late SplitEditor _split = _initialSplit();
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.initial != null;

  SplitEditor _initialSplit() {
    final expense = widget.initial;
    final editor = SplitEditor(
      mode: expense?.splitMode ?? SplitMode.equal,
      totalCents: expense?.amountCents,
      custom: {for (final m in widget.members) m.userId: null},
    );
    if (expense == null) return editor;
    return switch (expense.splitMode) {
      SplitMode.equal => editor.copyWith(
        selected: [for (final share in expense.shares) share.memberId],
      ),
      SplitMode.custom => editor.copyWith(
        custom: {
          for (final m in widget.members)
            m.userId: expense.shares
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
    if (text.isEmpty) return 'Introduce el importe.';
    final cents = tryParseEurosToCents(text);
    if (cents == null) return 'Escribe un importe como 12,50.';
    if (cents <= 0) return 'El importe debe ser mayor que cero.';
    if (cents > maxExpenseCents) {
      return 'El importe no puede superar ${formatCents(maxExpenseCents)}.';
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
    final draft = ExpenseDraft(
      id: _id,
      flatId: widget.flatId,
      title: _title.text,
      amountCents: _split.totalCents!,
      date: _date!,
      category: _category,
      paidBy: _paidBy!,
      splitMode: _split.mode,
      shares: _split.shares,
    );
    try {
      await ref.read(expensesRepositoryProvider).save(draft);
      if (!mounted) return;
      refreshExpenses(ref, widget.flatId);
      final messenger = ScaffoldMessenger.of(context);
      context.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Gasto guardado.')));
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
    return Form(
      key: _formKey,
      child: FormPage(
        title: _isEditing ? 'Editar gasto' : 'Nuevo gasto',
        children: [
          TextFormField(
            controller: _title,
            decoration: const InputDecoration(labelText: 'Concepto'),
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            maxLength: 100,
            validator: (value) {
              final text = (value ?? '').trim();
              if (text.isEmpty) return 'Introduce el concepto.';
              return null;
            },
          ),
          TextFormField(
            controller: _amount,
            decoration: const InputDecoration(
              labelText: 'Importe (€)',
              hintText: '12,50',
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: _validateAmount,
            onChanged: (text) => setState(
              () => _split = _split.copyWith(
                totalCents: () => tryParseEurosToCents(text),
              ),
            ),
          ),
          DateField(
            label: 'Fecha',
            value: _date,
            validator: (date) => date == null ? 'Elige la fecha.' : null,
            onChanged: (date) => setState(() => _date = date),
          ),
          DropdownButtonFormField<ExpenseCategory>(
            // Long option labels must not widen the form on small screens.
            isExpanded: true,
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Categoría'),
            items: [
              for (final category in ExpenseCategory.values)
                DropdownMenuItem(
                  value: category,
                  child: Text(expenseCategoryLabel(category)),
                ),
            ],
            onChanged: (value) => setState(() => _category = value!),
          ),
          DropdownButtonFormField<String>(
            key: const Key('paid-by'),
            // Long option labels must not widen the form on small screens.
            isExpanded: true,
            initialValue: _paidBy,
            decoration: const InputDecoration(
              labelText: 'Pagado por',
              hintText: 'Elige quién pagó',
            ),
            items: [
              for (final member in widget.members)
                DropdownMenuItem(
                  value: member.userId,
                  child: Text(member.displayName),
                ),
            ],
            validator: (value) => value == null ? 'Elige quién pagó.' : null,
            onChanged: (value) => setState(() => _paidBy = value),
          ),
          // Chips wrap to a new line on narrow screens instead of
          // overflowing like a segmented button would.
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (mode, label) in const [
                (SplitMode.equal, 'A partes iguales'),
                (SplitMode.custom, 'Personalizado'),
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
            const Text(
              'Marca quién participa. Si sobran céntimos, se asignan en el '
              'orden en que marques a las personas.',
            ),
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
            const Text(
              'Escribe lo que corresponde a cada persona. Deja vacío a quien '
              'no participa.',
            ),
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
                      ? 'Escribe un importe como 12,50.'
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
              _RemainingText(remainingCents: remaining),
          ],
          if (_error != null) FormErrorText(_error!),
          SubmitButton(
            label: 'Guardar gasto',
            submitting: _saving,
            // The form only saves when the split adds up to the total.
            onPressed: _split.canSave ? _save : null,
          ),
        ],
      ),
    );
  }
}

class _RemainingText extends StatelessWidget {
  const _RemainingText({required this.remainingCents});

  final int remainingCents;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (text, color) = switch (remainingCents) {
      0 => ('El reparto cuadra con el total.', GlowColors.of(context).credit),
      > 0 => (
        'Faltan ${formatCents(remainingCents)} por repartir.',
        colors.error,
      ),
      _ => (
        'Sobran ${formatCents(-remainingCents)}: el reparto supera el total.',
        colors.error,
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Text(text, style: TextStyle(color: color)),
    );
  }
}
