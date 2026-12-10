import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/money/money.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/glow.dart';
import '../../../l10n/l10n.dart';
import '../../flats/presentation/flats_providers.dart';
import '../../profile/presentation/member_avatar.dart';
import '../domain/expense_stats.dart';
import 'expense_labels.dart';
import 'expenses_providers.dart';

/// Read on every use, so a language change applies at once.
DateFormat get _monthFormat => DateFormat('MMM', formatLocale);
DateFormat get _longMonthFormat => DateFormat('MMMM y', formatLocale);

/// "Estadísticas" tab of the expenses: the total, spending per month, per
/// category and who paid it. Read-only, computed from the loaded expenses.
class ExpenseStatsView extends ConsumerWidget {
  const ExpenseStatsView({super.key, required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expenses = ref.watch(expensesProvider(flatId));
    final members = ref.watch(flatMembersProvider(flatId)).value ?? const [];
    final names = {
      for (final member in members) member.userId: member.displayName,
    };
    final avatars = {
      for (final member in members) member.userId: member.avatarPath,
    };
    final memberColors = GlowColors.of(context).memberColorsFor(members);
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;

    return AsyncContent(
      value: expenses,
      onRetry: () => refreshExpenses(ref, flatId),
      builder: (list) {
        final stats = computeExpenseStats(
          memberIds: [for (final member in members) member.userId],
          expenses: list,
        );
        if (stats.isEmpty) {
          return EmptyState(
            icon: Icons.insights_outlined,
            message: l10n.expensesStatsEmpty,
          );
        }
        final monthCount = stats.months.length;
        final largestCategory = stats.categories.first.cents;
        final largestPayer = stats.payers.fold<int>(
          0,
          (max, p) => p.cents > max ? p.cents : max,
        );

        return ListView(
          padding: centeredPadding(context, top: 20, bottom: 100),
          children: [
            Center(
              child: Text(
                l10n.expensesTotalSpent,
                style: textTheme.titleMedium,
              ),
            ),
            Center(
              child: Text(
                formatCents(stats.totalCents),
                style: textTheme.displayMedium,
              ),
            ),
            Center(
              child: Text(
                l10n.expensesStatsCountSummary(
                  l10n.expensesStatsExpenseCount(list.length),
                  l10n.expensesStatsMonthCount(monthCount),
                ),
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text(l10n.expensesStatsByMonth, style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              l10n.expensesStatsTapBar,
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            _MonthChart(months: stats.months),
            const SizedBox(height: 28),
            Text(l10n.expensesStatsByCategory, style: textTheme.titleLarge),
            const SizedBox(height: 8),
            for (final category in stats.categories)
              _BarRow(
                leading: Icon(
                  expenseCategoryIcon(category.category),
                  color: colors.onSurfaceVariant,
                ),
                label: expenseCategoryLabel(category.category, l10n),
                cents: category.cents,
                fraction: category.cents / largestCategory,
                color: colors.primary,
              ),
            const SizedBox(height: 28),
            Text(l10n.expensesStatsWhoPaid, style: textTheme.titleLarge),
            const SizedBox(height: 8),
            for (final payer in stats.payers)
              _BarRow(
                leading: MemberAvatar(
                  color: memberColors[payer.memberId] ?? colors.outline,
                  name: names[payer.memberId] ?? '?',
                  avatarPath: avatars[payer.memberId],
                  size: 28,
                ),
                label: names[payer.memberId] ?? l10n.expensesFormerMember,
                cents: payer.cents,
                fraction: largestPayer == 0 ? 0 : payer.cents / largestPayer,
                color: memberColors[payer.memberId] ?? colors.outline,
              ),
          ],
        );
      },
    );
  }
}

/// Monthly totals as vertical bars of one hue; the amount shows on touch
/// and in the semantics label, so it is never colour or shape alone.
class _MonthChart extends StatefulWidget {
  const _MonthChart({required this.months});

  final List<MonthTotal> months;

  @override
  State<_MonthChart> createState() => _MonthChartState();
}

class _MonthChartState extends State<_MonthChart> {
  /// The bar whose amount is showing. A tap keeps it until the next tap,
  /// instead of hiding it as soon as the finger lifts.
  int? _selected;

  void _onTouch(FlTouchEvent event, BarTouchResponse? response) {
    if (event is! FlTapUpEvent) return;
    final index = response?.spot?.touchedBarGroupIndex;
    setState(() => _selected = index == _selected ? null : index);
  }

  @override
  Widget build(BuildContext context) {
    final months = widget.months;
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final largest = months.fold<int>(0, (m, e) => e.cents > m ? e.cents : m);
    // Headroom above the tallest bar, so its amount fits inside the chart.
    final top = largest / 100 * 1.35;
    // Fewer, wider bars for a short period; thin ones for a whole year.
    final barWidth = months.length <= 4 ? 28.0 : 14.0;

    return Semantics(
      label: [
        for (final m in months)
          '${_longMonthFormat.format(m.month)}: ${formatCents(m.cents)}',
      ].join('. '),
      child: ExcludeSemantics(
        child: SizedBox(
          height: 200,
          child: BarChart(
            BarChartData(
              maxY: top == 0 ? 1 : top,
              alignment: BarChartAlignment.spaceAround,
              borderData: FlBorderData(show: false),
              gridData: FlGridData(
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: colors.outlineVariant.withValues(alpha: 0.5),
                  strokeWidth: 1,
                ),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 44,
                    getTitlesWidget: (value, meta) =>
                        value == meta.max || value == 0
                        ? const SizedBox.shrink()
                        : SideTitleWidget(
                            meta: meta,
                            child: Text(
                              l10n.expensesChartAxisAmount(
                                value.round().toString(),
                              ),
                              style: textTheme.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) => SideTitleWidget(
                      meta: meta,
                      child: Text(
                        _monthFormat.format(months[value.toInt()].month),
                        style: textTheme.labelSmall,
                      ),
                    ),
                  ),
                ),
              ),
              barTouchData: BarTouchData(
                handleBuiltInTouches: false,
                touchCallback: _onTouch,
                touchTooltipData: BarTouchTooltipData(
                  fitInsideVertically: true,
                  getTooltipColor: (_) => colors.inverseSurface,
                  getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                    formatCents(months[group.x].cents),
                    TextStyle(color: colors.onInverseSurface),
                  ),
                ),
              ),
              barGroups: [
                for (final (index, month) in months.indexed)
                  BarChartGroupData(
                    x: index,
                    showingTooltipIndicators: index == _selected
                        ? const [0]
                        : const [],
                    barRods: [
                      BarChartRodData(
                        toY: month.cents / 100,
                        width: barWidth,
                        color: colors.primary,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            duration: reduceMotion(context)
                ? Duration.zero
                : const Duration(milliseconds: 600),
            curve: glowCurve,
          ),
        ),
      ),
    );
  }
}

/// One labelled horizontal bar: what it is, the amount in words and a bar
/// scaled against the largest of its list.
class _BarRow extends StatelessWidget {
  const _BarRow({
    required this.leading,
    required this.label,
    required this.cents,
    required this.fraction,
    required this.color,
  });

  final Widget leading;
  final String label;
  final int cents;
  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final track = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 32, child: Center(child: leading)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(label, overflow: TextOverflow.ellipsis),
                    ),
                    Text(formatCents(cents), style: textTheme.labelLarge),
                  ],
                ),
                const SizedBox(height: 6),
                ExcludeSemantics(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: fraction),
                    duration: reduceMotion(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 700),
                    curve: glowCurve,
                    builder: (context, value, _) => ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: value,
                        minHeight: 8,
                        color: color,
                        backgroundColor: track,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
