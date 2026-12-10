import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/adaptive_layout.dart';
import '../../../core/errors/error_view.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/money/money.dart';
import '../../../core/widgets/async_content.dart';
import '../../../l10n/l10n.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../flats/presentation/flats_providers.dart';
import '../domain/expense.dart';
import 'expense_labels.dart';
import 'expenses_providers.dart';
import 'expenses_screen.dart';

class ExpenseDetailScreen extends ConsumerStatefulWidget {
  const ExpenseDetailScreen({
    super.key,
    required this.flatId,
    required this.expenseId,
  });

  final String flatId;
  final String expenseId;

  @override
  ConsumerState<ExpenseDetailScreen> createState() =>
      _ExpenseDetailScreenState();
}

class _ExpenseDetailScreenState extends ConsumerState<ExpenseDetailScreen> {
  bool _deleting = false;

  Future<void> _delete(Expense expense) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.expensesDeleteTitle),
        content: Text(context.l10n.expensesDeleteBody(expense.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.coreCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.coreDelete),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false) || _deleting) return;
    setState(() => _deleting = true);
    try {
      await ref.read(expensesRepositoryProvider).delete(expense.id);
      if (!mounted) return;
      refreshExpenses(ref, widget.flatId);
      context.pop();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(userMessageFor(error))));
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expenses = ref.watch(expensesProvider(widget.flatId));
    final members =
        ref.watch(flatMembersProvider(widget.flatId)).value ?? const [];
    final permissions = ref
        .watch(flatProvider(widget.flatId))
        .value
        ?.permissions;
    final userId = ref.watch(currentUserProvider)?.id ?? '';
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.expensesDetailTitle)),
      body: AsyncContent(
        value: expenses,
        onRetry: () => refreshExpenses(ref, widget.flatId),
        builder: (list) {
          final expense = list
              .where((e) => e.id == widget.expenseId)
              .firstOrNull;
          if (expense == null) {
            return Center(child: Text(l10n.expensesNotFound));
          }
          final names = {for (final m in members) m.userId: m.displayName};
          final canEdit =
              permissions?.canEditItem(
                createdBy: expense.createdBy,
                userId: userId,
              ) ??
              false;

          return ListView(
            padding: centeredPadding(context, top: 16, bottom: 16),
            children: [
              Text(expense.title, style: textTheme.headlineSmall),
              Text(
                formatCents(expense.amountCents),
                style: textTheme.displaySmall,
              ),
              const SizedBox(height: 8),
              Text(formatLongDate(expense.date)),
              Text(expenseCategoryLabel(expense.category, l10n)),
              Text(l10n.expensesPaidByName(names[expense.paidBy] ?? '…')),
              Text(
                l10n.expensesRecordedBy(names[expense.createdBy] ?? '…'),
                style: textTheme.bodySmall,
              ),
              const Divider(height: 32),
              Text(
                expense.splitMode == SplitMode.equal
                    ? l10n.expensesSplitEqualTitle
                    : l10n.expensesSplitCustomTitle,
                style: textTheme.titleMedium,
              ),
              for (final (name, cents) in shareLines(expense, members))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(name),
                  trailing: Text(formatCents(cents)),
                ),
              if (canEdit) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => context.push(
                    '/flats/${widget.flatId}/expenses/${expense.id}/edit',
                  ),
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(l10n.expensesEdit),
                ),
                TextButton.icon(
                  onPressed: _deleting ? null : () => _delete(expense),
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l10n.expensesDeleteExpense),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
