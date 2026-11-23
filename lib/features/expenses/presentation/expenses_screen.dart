import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatting/dates.dart';
import '../../../core/money/money.dart';
import '../../../core/widgets/async_content.dart';
import '../../flats/domain/flat.dart';
import '../../flats/presentation/flats_providers.dart';
import '../domain/balance.dart';
import '../domain/expense.dart';
import 'expense_labels.dart';
import 'expenses_providers.dart';

/// Expenses of a flat: the list with filters and the balance summary.
class ExpensesScreen extends ConsumerWidget {
  const ExpensesScreen({super.key, required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissions = ref.watch(flatProvider(flatId)).value?.permissions;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Gastos'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Gastos'),
              Tab(text: 'Resumen'),
            ],
          ),
        ),
        floatingActionButton: permissions?.canCreateContent ?? false
            ? FloatingActionButton.extended(
                onPressed: () => context.push('/flats/$flatId/expenses/new'),
                icon: const Icon(Icons.add),
                label: const Text('Nuevo gasto'),
              )
            : null,
        body: TabBarView(
          children: [
            _ExpenseList(flatId: flatId),
            _BalanceSummary(flatId: flatId),
          ],
        ),
      ),
    );
  }
}

Map<String, String> _namesById(List<FlatMember> members) => {
  for (final member in members) member.userId: member.displayName,
};

class _ExpenseList extends ConsumerStatefulWidget {
  const _ExpenseList({required this.flatId});

  final String flatId;

  @override
  ConsumerState<_ExpenseList> createState() => _ExpenseListState();
}

class _ExpenseListState extends ConsumerState<_ExpenseList> {
  ExpenseCategory? _category;
  String? _paidBy;

  void _reload() => refreshExpenses(ref, widget.flatId);

  @override
  Widget build(BuildContext context) {
    final expenses = ref.watch(expensesProvider(widget.flatId));
    final members =
        ref.watch(flatMembersProvider(widget.flatId)).value ?? const [];
    final names = _namesById(members);

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Row(
            children: [
              DropdownButton<String?>(
                value: _paidBy,
                hint: const Text('Pagado por: todos'),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Pagado por: todos'),
                  ),
                  for (final member in members)
                    DropdownMenuItem(
                      value: member.userId,
                      child: Text('Pagado por: ${member.displayName}'),
                    ),
                ],
                onChanged: (value) => setState(() => _paidBy = value),
              ),
              const SizedBox(width: 8),
              for (final category in ExpenseCategory.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    avatar: Icon(expenseCategoryIcon(category), size: 18),
                    label: Text(expenseCategoryLabel(category)),
                    selected: _category == category,
                    onSelected: (selected) =>
                        setState(() => _category = selected ? category : null),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: AsyncContent(
            value: expenses,
            onRetry: _reload,
            builder: (list) {
              final visible = filterExpenses(
                list,
                category: _category,
                paidBy: _paidBy,
              );
              return RefreshIndicator(
                onRefresh: () {
                  _reload();
                  return ref.read(expensesProvider(widget.flatId).future);
                },
                child: visible.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(32),
                        children: [
                          const Icon(Icons.receipt_long_outlined, size: 56),
                          const SizedBox(height: 16),
                          Text(
                            list.isEmpty
                                ? 'Todavía no hay gastos.'
                                : 'No hay gastos con estos filtros.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      )
                    : ListView(
                        padding: const EdgeInsets.only(bottom: 96),
                        children: [
                          for (final expense in visible)
                            ListTile(
                              leading: Icon(
                                expenseCategoryIcon(expense.category),
                              ),
                              title: Text(expense.title),
                              subtitle: Text(
                                '${formatDate(expense.date)} · Pagó '
                                '${names[expense.paidBy] ?? '…'}',
                              ),
                              trailing: Text(
                                formatCents(expense.amountCents),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              onTap: () => context.push(
                                '/flats/${widget.flatId}/expenses/${expense.id}',
                              ),
                            ),
                        ],
                      ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BalanceSummary extends ConsumerWidget {
  const _BalanceSummary({required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(balanceProvider(flatId));
    final members = ref.watch(flatMembersProvider(flatId)).value ?? const [];
    final names = _namesById(members);
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return AsyncContent(
      value: balance,
      onRetry: () => refreshExpenses(ref, flatId),
      builder: (summary) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text('Total gastado', style: textTheme.labelLarge),
                  Text(
                    formatCents(summary.totalCents),
                    style: textTheme.headlineMedium,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          for (final member in summary.members)
            Card(
              child: ListTile(
                leading: Icon(
                  balanceIcon(member.status),
                  color: balanceColor(member.status, colors),
                ),
                title: Text(names[member.memberId] ?? '…'),
                subtitle: Text(
                  'Ha pagado ${formatCents(member.paidCents)} · '
                  'Le corresponde ${formatCents(member.assignedCents)}',
                ),
                trailing: Text(
                  balanceLabel(member),
                  style: textTheme.labelLarge?.copyWith(
                    color: balanceColor(member.status, colors),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            'Saldo = lo que ha pagado − lo que le corresponde. '
            'La suma de todos los saldos es siempre cero.',
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Exposed for the detail screen: name and share lines of an expense.
List<(String name, int cents)> shareLines(
  Expense expense,
  List<FlatMember> members,
) {
  final names = _namesById(members);
  return [
    for (final share in expense.shares)
      (names[share.memberId] ?? '…', share.amountCents),
  ];
}

/// Exposed for tests and the detail screen.
MemberBalance? balanceOf(BalanceSummary summary, String memberId) =>
    summary.members.where((m) => m.memberId == memberId).firstOrNull;
