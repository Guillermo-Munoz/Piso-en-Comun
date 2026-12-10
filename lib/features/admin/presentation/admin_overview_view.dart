import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/money/money.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/glow.dart';
import '../../../l10n/l10n.dart';
import '../domain/admin.dart';
import 'admin_activity_view.dart';
import 'admin_common.dart';
import 'admin_providers.dart';

// Built on every use, so a language change applies at once.
DateFormat get _monthFormat => DateFormat('MMM', formatLocale);
DateFormat get _longMonthFormat => DateFormat('MMMM y', formatLocale);

/// Change against the previous period, as «+50 %» or «−10 %» («+50%» in
/// English); null when the previous period was empty and a percentage would
/// mean nothing.
String? trendText(int current, int previous, [AppLocalizations? l10n]) {
  if (previous == 0) return null;
  final t = l10n ?? currentL10n;
  final pct = ((current - previous) / previous * 100).round();
  return pct >= 0 ? t.adminTrendUp(pct) : t.adminTrendDown(-pct);
}

/// Totals with their trend, two monthly charts and the latest moderation.
class AdminOverviewView extends ConsumerWidget {
  const AdminOverviewView({super.key, required this.onOpenActivity});

  final VoidCallback onOpenActivity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncContent(
      value: ref.watch(adminStatsProvider),
      onRetry: () => ref.invalidate(adminStatsProvider),
      builder: (stats) {
        final l10n = context.l10n;
        final width = MediaQuery.sizeOf(context).width;
        final twoCharts = width >= 1100;
        final signups = _ChartCard(
          title: l10n.adminChartSignups,
          months: stats.signupsByMonth,
          valueText: l10n.adminSignupCount,
          axisText: (v) => '${v.round()}',
        );
        final expenses = _ChartCard(
          title: l10n.adminChartExpenses,
          months: stats.expensesByMonth,
          valueText: formatCents,
          axisText: (v) => l10n.adminChartEuroAxis((v / 100).round()),
        );
        return RefreshIndicator(
          onRefresh: () => ref.refresh(adminStatsProvider.future),
          child: ListView(
            padding: adminPadding(context),
            children: [
              // Equal columns, as many as fit (at most one row of five), so no
              // tile is left alone on a row.
              LayoutBuilder(
                builder: (context, constraints) {
                  final kpis = _kpis(stats, l10n);
                  final columns = ((constraints.maxWidth + 12) ~/ 192).clamp(
                    1,
                    kpis.length,
                  );
                  final tileWidth =
                      (constraints.maxWidth - 12 * (columns - 1)) / columns;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final kpi in kpis)
                        SizedBox(width: tileWidth, child: kpi),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              if (twoCharts)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: signups),
                    const SizedBox(width: 16),
                    Expanded(child: expenses),
                  ],
                )
              else ...[
                signups,
                const SizedBox(height: 16),
                expenses,
              ],
              const SizedBox(height: 24),
              _RecentActivity(onOpenAll: onOpenActivity),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _kpis(AdminStats s, AppLocalizations l10n) {
    final usersTrend = trendText(s.usersNew30d, s.usersNewPrev30d, l10n);
    final expensesTrend = trendText(
      s.expensesMonthCents,
      s.expensesPrevMonthCents,
      l10n,
    );
    return [
      _Kpi(
        label: l10n.adminSectionUsers,
        value: '${s.usersTotal}',
        detail:
            '${l10n.adminKpiNewUsers(s.usersNew30d)}'
            '${usersTrend == null ? '' : ' · $usersTrend'}',
      ),
      _Kpi(
        label: l10n.adminSectionFlats,
        value: '${s.flatsTotal}',
        detail: [
          l10n.adminKpiFlatsActive(s.flatsActive),
          l10n.adminKpiFlatsUpcoming(s.flatsUpcoming),
          l10n.adminKpiFlatsArchived(s.flatsArchived),
        ].join(' · '),
      ),
      _Kpi(
        label: l10n.adminKpiExpensesMonth,
        value: formatCents(s.expensesMonthCents),
        detail: expensesTrend == null
            ? l10n.adminKpiNoExpensesLastMonth
            : l10n.adminKpiVsLastMonth(expensesTrend),
      ),
      _Kpi(
        label: l10n.adminKpiOpenIssues,
        value: '${s.issuesOpen}',
        detail: l10n.adminKpiExpensesTotal(s.expensesTotal),
      ),
      _Kpi(
        label: l10n.adminKpiBlocked,
        value: '${s.usersBlocked}',
        detail: s.usersBlocked == 0
            ? l10n.adminKpiNobodyBlocked
            : l10n.adminKpiBlockedDetail,
      ),
    ];
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.label, required this.value, required this.detail});

  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      key: ValueKey('kpi-$label'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              detail,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A single-series bar chart of the last twelve months. One series, so one
/// hue and no legend; a tap shows the month's value.
class _ChartCard extends StatefulWidget {
  const _ChartCard({
    required this.title,
    required this.months,
    required this.valueText,
    required this.axisText,
  });

  final String title;
  final List<MonthValue> months;
  final String Function(int value) valueText;
  final String Function(double value) axisText;

  @override
  State<_ChartCard> createState() => _ChartCardState();
}

class _ChartCardState extends State<_ChartCard> {
  int? _selected;

  void _onTouch(FlTouchEvent event, BarTouchResponse? response) {
    if (event is! FlTapUpEvent) return;
    final index = response?.spot?.touchedBarGroupIndex;
    setState(() => _selected = index == _selected ? null : index);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final months = widget.months;
    final largest = months.fold<int>(0, (m, e) => e.value > m ? e.value : m);
    final top = largest * 1.3;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title, style: theme.textTheme.titleMedium),
            Text(
              context.l10n.adminChartLast12Months,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Semantics(
              label: [
                for (final m in months)
                  '${_longMonthFormat.format(m.month)}: '
                      '${widget.valueText(m.value)}',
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
                            reservedSize: 48,
                            getTitlesWidget: (value, meta) =>
                                value == meta.max || value == 0
                                ? const SizedBox.shrink()
                                : SideTitleWidget(
                                    meta: meta,
                                    child: Text(
                                      widget.axisText(value),
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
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
                                _monthFormat.format(
                                  months[value.toInt()].month,
                                ),
                                style: theme.textTheme.labelSmall,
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
                          getTooltipItem: (group, _, _, _) => BarTooltipItem(
                            widget.valueText(months[group.x].value),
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
                                toY: month.value.toDouble(),
                                width: 14,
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
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentActivity extends ConsumerWidget {
  const _RecentActivity({required this.onOpenAll});

  final VoidCallback onOpenAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final log = ref.watch(adminAuditLogProvider);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.adminRecentActivity,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: onOpenAll,
                  child: Text(l10n.adminViewAll),
                ),
              ],
            ),
            switch (log) {
              AsyncData(:final value) when value.isEmpty => Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(l10n.adminNoModeration),
              ),
              AsyncData(:final value) => Column(
                children: [for (final e in value.take(5)) AuditTile(e)],
              ),
              AsyncError() => Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(l10n.adminActivityLoadFailed),
              ),
              _ => const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              ),
            },
          ],
        ),
      ),
    );
  }
}
