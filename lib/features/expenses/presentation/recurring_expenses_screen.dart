import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/adaptive_layout.dart';
import '../../../core/errors/error_view.dart';
import '../../../core/money/money.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/glow.dart';
import '../../../l10n/l10n.dart';
import '../../flats/presentation/flats_providers.dart';
import '../domain/expense_template.dart';
import 'expense_labels.dart';
import 'recurring_providers.dart';

/// Monthly expense templates of a flat. Only the owner of an active flat
/// reaches it; the actions are hidden for anyone else as well.
class RecurringExpensesScreen extends ConsumerStatefulWidget {
  const RecurringExpensesScreen({super.key, required this.flatId});

  final String flatId;

  @override
  ConsumerState<RecurringExpensesScreen> createState() =>
      _RecurringExpensesScreenState();
}

class _RecurringExpensesScreenState
    extends ConsumerState<RecurringExpensesScreen> {
  bool _deleting = false;

  String get _base => '/flats/${widget.flatId}/expenses/recurring';

  void _reload() {
    refreshTemplates(ref, widget.flatId);
    ref.invalidate(flatMembersProvider(widget.flatId));
  }

  Future<void> _delete(ExpenseTemplate template) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.expensesDeleteTemplateTitle),
        content: Text(context.l10n.expensesDeleteTemplateBody(template.title)),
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
      await ref.read(recurringRepositoryProvider).deleteTemplate(template.id);
      if (!mounted) return;
      refreshTemplates(ref, widget.flatId);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.expensesTemplateDeleted)),
      );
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
    final canManage =
        ref
            .watch(flatProvider(widget.flatId))
            .value
            ?.permissions
            .canManageRecurring ??
        false;
    final templates = ref.watch(expenseTemplatesProvider(widget.flatId));
    final members =
        ref.watch(flatMembersProvider(widget.flatId)).value ?? const [];
    final names = {for (final m in members) m.userId: m.displayName};
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.expensesRecurringTitle)),
      floatingActionButton: canManage
          ? GlowButton(
              onPressed: () => context.push('$_base/new'),
              icon: Icons.add,
              label: l10n.expensesNewTemplate,
            )
          : null,
      body: AsyncContent(
        value: templates,
        onRetry: _reload,
        builder: (list) => RefreshIndicator(
          onRefresh: () {
            _reload();
            return ref.read(expenseTemplatesProvider(widget.flatId).future);
          },
          child: list.isEmpty
              ? EmptyState(
                  icon: Icons.event_repeat,
                  message: l10n.expensesRecurringEmpty,
                )
              : ListView(
                  padding: centeredPadding(context, top: 8, bottom: 112),
                  children: [
                    if (canManage)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: FilledButton.tonalIcon(
                          onPressed: () => context.push('$_base/generate'),
                          icon: const Icon(Icons.playlist_add_check),
                          label: Text(l10n.expensesGenerateMonth),
                        ),
                      ),
                    for (final (index, template) in list.indexed)
                      Entrance(
                        key: ValueKey(template.id),
                        index: index,
                        child: Card(
                          child: ListTile(
                            leading: Icon(
                              expenseCategoryIcon(template.category),
                              semanticLabel: expenseCategoryLabel(
                                template.category,
                                l10n,
                              ),
                            ),
                            title: Text(template.title),
                            subtitle: Text(
                              l10n.expensesTemplateSubtitle(
                                template.dayOfMonth.toString(),
                                names[template.paidBy] ?? '…',
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(formatCents(template.amountCents)),
                                if (canManage)
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    tooltip: l10n.expensesDeleteTemplate,
                                    onPressed: _deleting
                                        ? null
                                        : () => _delete(template),
                                  ),
                              ],
                            ),
                            onTap: canManage
                                ? () =>
                                      context.push('$_base/${template.id}/edit')
                                : null,
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}
