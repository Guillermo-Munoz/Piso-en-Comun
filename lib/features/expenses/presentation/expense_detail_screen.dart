import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/adaptive_layout.dart';
import '../../../core/errors/error_view.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/money/money.dart';
import '../../../core/widgets/async_content.dart';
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
        title: const Text('¿Eliminar el gasto?'),
        content: Text(
          '«${expense.title}» y su reparto desaparecerán y el balance se '
          'recalculará.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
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

    return Scaffold(
      appBar: AppBar(title: const Text('Gasto')),
      body: AsyncContent(
        value: expenses,
        onRetry: () => refreshExpenses(ref, widget.flatId),
        builder: (list) {
          final expense = list
              .where((e) => e.id == widget.expenseId)
              .firstOrNull;
          if (expense == null) {
            return const Center(
              child: Text('Este gasto ya no existe o no tienes acceso.'),
            );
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
              Text(expenseCategoryLabel(expense.category)),
              Text('Pagó ${names[expense.paidBy] ?? '…'}'),
              Text(
                'Registrado por ${names[expense.createdBy] ?? '…'}',
                style: textTheme.bodySmall,
              ),
              const Divider(height: 32),
              Text(
                expense.splitMode == SplitMode.equal
                    ? 'Reparto a partes iguales'
                    : 'Reparto por importes',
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
                  label: const Text('Editar'),
                ),
                TextButton.icon(
                  onPressed: _deleting ? null : () => _delete(expense),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Eliminar gasto'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
