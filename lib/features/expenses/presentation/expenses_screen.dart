import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/adaptive_layout.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/money/money.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/connection_recovery.dart';
import '../../../core/widgets/glow.dart';
import '../../../l10n/l10n.dart';
import '../../flats/domain/flat.dart';
import '../../flats/presentation/flats_providers.dart';
import '../../profile/presentation/member_avatar.dart';
import '../domain/balance.dart';
import '../domain/expense.dart';
import 'expense_labels.dart';
import 'expense_stats_view.dart';
import 'expenses_csv.dart';
import 'expenses_providers.dart';

/// Expenses of a flat: the list with filters and the balance summary.
class ExpensesScreen extends ConsumerWidget {
  const ExpensesScreen({super.key, required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissions = ref.watch(flatProvider(flatId)).value?.permissions;
    final l10n = context.l10n;
    final screen = DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.expensesTitle),
          actions: [
            _CsvExportButton(flatId: flatId),
            if (permissions?.canManageRecurring ?? false)
              IconButton(
                icon: const Icon(Icons.event_repeat),
                tooltip: l10n.expensesRecurringTitle,
                onPressed: () =>
                    context.push('/flats/$flatId/expenses/recurring'),
              ),
          ],
          // Three tabs share the width: with a large system font the
          // labels shrink a little instead of being cut off. On a wide
          // window they stay together in the centre.
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(kTextTabBarHeight),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: readableContentWidth,
                ),
                child: TabBar(
                  labelPadding: const EdgeInsets.symmetric(horizontal: 8),
                  tabs: [
                    for (final label in [
                      l10n.expensesTitle,
                      l10n.expensesTabSummary,
                      l10n.expensesTabStats,
                    ])
                      Tab(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(label),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        floatingActionButton: permissions?.canCreateContent ?? false
            ? GlowButton(
                onPressed: () => context.push('/flats/$flatId/expenses/new'),
                icon: Icons.add,
                label: l10n.expensesNewExpense,
              )
            : null,
        body: TabBarView(
          children: [
            _ExpenseList(flatId: flatId),
            _BalanceSummary(flatId: flatId),
            ExpenseStatsView(flatId: flatId),
          ],
        ),
      ),
    );
    // One recovery for the whole screen: the balance tab is computed from
    // the same expenses, so it reloads and recovers with them.
    return ConnectionRecovery(
      provider: expensesProvider(flatId),
      onReload: () => refreshExpenses(ref, flatId),
      recoveredMessage: l10n.expensesRecovered,
      child: screen,
    );
  }
}

/// Profile photo paths by member id; null for members without one.
Map<String, String?> _avatarPathsById(List<FlatMember> members) => {
  for (final member in members) member.userId: member.avatarPath,
};

/// Exports the expenses and the balance summary as a CSV file. Every member
/// can do it: it only reads what they can already see.
class _CsvExportButton extends ConsumerStatefulWidget {
  const _CsvExportButton({required this.flatId});

  final String flatId;

  @override
  ConsumerState<_CsvExportButton> createState() => _CsvExportButtonState();
}

class _CsvExportButtonState extends ConsumerState<_CsvExportButton> {
  bool _busy = false;

  Future<void> _export() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final flatId = widget.flatId;
      final expenses = await ref.read(expensesProvider(flatId).future);
      final summary = await ref.read(balanceProvider(flatId).future);
      final members = await ref.read(flatMembersProvider(flatId).future);
      final title = ref.read(flatProvider(flatId)).value?.flat.title ?? '';
      final csv = buildExpensesCsv(
        expenses: expenses,
        namesById: _namesById(members),
        summary: summary,
        l10n: l10n,
      );
      final saved = await ref
          .read(expensesCsvSaverProvider)
          .save(csv, expensesCsvFileName(title, l10n));
      if (saved) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.expensesCsvSaved)));
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.expensesCsvFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    icon: const Icon(Icons.file_download_outlined),
    tooltip: context.l10n.expensesCsvExport,
    onPressed: _busy ? null : _export,
  );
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
    final avatars = _avatarPathsById(members);
    final memberColors = GlowColors.of(context).memberColorsFor(members);
    final l10n = context.l10n;

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: centeredPadding(context, top: 8, side: 12),
          child: Row(
            children: [
              DropdownButton<String?>(
                value: _paidBy,
                hint: Text(l10n.expensesPaidByAll),
                items: [
                  DropdownMenuItem(
                    value: null,
                    child: Text(l10n.expensesPaidByAll),
                  ),
                  for (final member in members)
                    DropdownMenuItem(
                      value: member.userId,
                      child: Text(
                        l10n.expensesPaidByMember(member.displayName),
                      ),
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
                    label: Text(expenseCategoryLabel(category, l10n)),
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
                    ? EmptyState(
                        icon: Icons.receipt_long_outlined,
                        message: list.isEmpty
                            ? l10n.expensesEmpty
                            : l10n.expensesEmptyFiltered,
                      )
                    : ListView(
                        padding: centeredPadding(context, top: 8, bottom: 112),
                        children: [
                          for (final (index, expense) in visible.indexed)
                            Entrance(
                              key: ValueKey(expense.id),
                              index: index,
                              // Each receipt is held by its payer's magnet.
                              child: AuthorRow(
                                memberColor:
                                    memberColors[expense.paidBy] ??
                                    Theme.of(context).colorScheme.outline,
                                author: names[expense.paidBy] ?? '',
                                orb: MemberAvatar(
                                  color:
                                      memberColors[expense.paidBy] ??
                                      Theme.of(context).colorScheme.outline,
                                  name: names[expense.paidBy] ?? '',
                                  avatarPath: avatars[expense.paidBy],
                                  size: 30,
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.only(
                                    left: 8,
                                    right: 12,
                                  ),
                                  leading: Icon(
                                    expenseCategoryIcon(expense.category),
                                    semanticLabel: expenseCategoryLabel(
                                      expense.category,
                                      l10n,
                                    ),
                                  ),
                                  title: Text(expense.title),
                                  subtitle: Text(
                                    l10n.expensesListSubtitle(
                                      formatDate(expense.date),
                                      names[expense.paidBy] ?? '…',
                                    ),
                                  ),
                                  trailing: Text(
                                    formatCents(expense.amountCents),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontFamily: appFont,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                  onTap: () => context.push(
                                    '/flats/${widget.flatId}/expenses/${expense.id}',
                                  ),
                                ),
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
    final avatars = _avatarPathsById(members);
    final memberColors = GlowColors.of(context).memberColorsFor(members);
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;

    return AsyncContent(
      value: balance,
      onRetry: () => refreshExpenses(ref, flatId),
      builder: (summary) {
        final largest = summary.members.fold<int>(
          0,
          (max, m) => m.balanceCents.abs() > max ? m.balanceCents.abs() : max,
        );
        return ListView(
          padding: centeredPadding(context, top: 20, bottom: 112),
          children: [
            Entrance(
              child: Column(
                children: [
                  Text(l10n.expensesTotalSpent, style: textTheme.titleMedium),
                  AnimatedMoney(
                    cents: summary.totalCents,
                    style: textTheme.displayMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            for (final (index, member) in summary.members.indexed)
              Entrance(
                index: index + 1,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            MemberAvatar(
                              color:
                                  memberColors[member.memberId] ??
                                  colors.primary,
                              name: names[member.memberId] ?? '',
                              avatarPath: avatars[member.memberId],
                              size: 36,
                            ),
                            const SizedBox(width: 12),
                            // Name above its status, so a long amount never
                            // squeezes the name on a narrow phone.
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    names[member.memberId] ?? '…',
                                    style: textTheme.titleMedium,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Icon(
                                        balanceIcon(member.status),
                                        size: 18,
                                        color: balanceColor(
                                          member.status,
                                          context,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          balanceLabel(member, l10n),
                                          style: textTheme.labelLarge?.copyWith(
                                            color: balanceColor(
                                              member.status,
                                              context,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _BalanceBar(
                          cents: member.balanceCents,
                          largest: largest,
                          color: balanceColor(member.status, context),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.expensesPaidAndShare(
                            formatCents(member.paidCents),
                            formatCents(member.assignedCents),
                          ),
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Text(l10n.expensesBalanceExplanation, style: textTheme.bodySmall),
          ],
        );
      },
    );
  }
}

/// A bar growing from the zero line: right for money to receive, left for
/// money to pay, scaled against the largest balance of the flat.
class _BalanceBar extends StatelessWidget {
  const _BalanceBar({
    required this.cents,
    required this.largest,
    required this.color,
  });

  final int cents;
  final int largest;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final target = largest == 0 ? 0.0 : cents / largest;
    return ExcludeSemantics(
      child: SizedBox(
        height: 14,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: target),
          duration: reduceMotion(context)
              ? Duration.zero
              : const Duration(milliseconds: 900),
          curve: glowCurve,
          builder: (context, value, _) => CustomPaint(
            painter: _BalanceBarPainter(
              value: value,
              color: color,
              track: colors.surfaceContainerHighest,
              zero: colors.outline,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class _BalanceBarPainter extends CustomPainter {
  _BalanceBarPainter({
    required this.value,
    required this.color,
    required this.track,
    required this.zero,
  });

  final double value;
  final Color color;
  final Color track;
  final Color zero;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, radius),
      Paint()..color = track,
    );
    final mid = size.width / 2;
    final length = mid * value.clamp(-1.0, 1.0);
    if (length.abs() > 0.5) {
      final rect = length > 0
          ? Rect.fromLTRB(mid, 0, mid + length, size.height)
          : Rect.fromLTRB(mid + length, 0, mid, size.height);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, radius),
        Paint()..color = color,
      );
    }
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(mid, size.height / 2),
        width: 2,
        height: size.height + 6,
      ),
      Paint()..color = zero,
    );
  }

  @override
  bool shouldRepaint(_BalanceBarPainter old) =>
      old.value != value || old.color != color || old.track != track;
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
