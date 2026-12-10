import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/widgets/async_content.dart';
import '../../../l10n/l10n.dart';
import '../domain/admin.dart';
import 'admin_common.dart';
import 'admin_providers.dart';

enum _FlatFilter { all, active, upcoming, archived }

/// Every flat, searchable and filterable, with archive, reopen and delete.
class AdminFlatsView extends ConsumerStatefulWidget {
  const AdminFlatsView({super.key});

  @override
  ConsumerState<AdminFlatsView> createState() => _AdminFlatsViewState();
}

class _AdminFlatsViewState extends ConsumerState<AdminFlatsView> {
  String _query = '';
  _FlatFilter _filter = _FlatFilter.all;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    return AsyncContent(
      value: ref.watch(adminFlatsProvider),
      onRetry: () => ref.invalidate(adminFlatsProvider),
      builder: (flats) {
        final l10n = context.l10n;
        int count(AdminFlatState s) =>
            flats.where((f) => f.stateOn(today) == s).length;
        bool matches(AdminFlat f) {
          final q = _query.trim().toLowerCase();
          final byText =
              q.isEmpty ||
              f.title.toLowerCase().contains(q) ||
              (f.ownerName ?? '').toLowerCase().contains(q);
          final state = f.stateOn(today);
          final byFilter = switch (_filter) {
            _FlatFilter.all => true,
            _FlatFilter.active => state == AdminFlatState.active,
            _FlatFilter.upcoming => state == AdminFlatState.upcoming,
            _FlatFilter.archived => state == AdminFlatState.archived,
          };
          return byText && byFilter;
        }

        final shown = flats.where(matches).toList();
        final wide = MediaQuery.sizeOf(context).width >= 840;
        FilterChip chip(_FlatFilter f, String label) => FilterChip(
          label: Text(label),
          selected: _filter == f,
          onSelected: (_) => setState(() => _filter = f),
        );
        return RefreshIndicator(
          onRefresh: () => ref.refresh(adminFlatsProvider.future),
          child: ListView(
            padding: adminPadding(context),
            children: [
              ListToolbar(
                hint: l10n.adminFlatsSearch,
                onSearch: (q) => setState(() => _query = q),
                filters: [
                  chip(_FlatFilter.all, l10n.adminFilterAll(flats.length)),
                  chip(
                    _FlatFilter.active,
                    l10n.adminFilterActive(count(AdminFlatState.active)),
                  ),
                  chip(
                    _FlatFilter.upcoming,
                    l10n.adminFilterUpcoming(count(AdminFlatState.upcoming)),
                  ),
                  chip(
                    _FlatFilter.archived,
                    l10n.adminFilterArchived(count(AdminFlatState.archived)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (shown.isEmpty)
                EmptyListMessage(l10n.adminFlatsNoMatch)
              else if (wide)
                _FlatsTable(shown, today: today)
              else
                for (final flat in shown) _FlatTile(flat, today: today),
            ],
          ),
        );
      },
    );
  }
}

Widget _status(AdminFlat flat, DateTime today, AppLocalizations l10n) =>
    switch (flat.stateOn(today)) {
      AdminFlatState.active => StatusLabel(
        l10n.adminStatusActive,
        tone: StatusTone.good,
      ),
      AdminFlatState.upcoming => StatusLabel(
        l10n.adminStatusUpcoming,
        tone: StatusTone.info,
      ),
      AdminFlatState.archived => StatusLabel(l10n.adminStatusArchived),
    };

enum _FlatAction { archive, reopen, delete }

class _FlatMenu extends ConsumerWidget {
  const _FlatMenu(this.flat);

  final AdminFlat flat;

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    _FlatAction action,
  ) async {
    final repo = ref.read(adminRepositoryProvider);
    final l10n = context.l10n;
    switch (action) {
      case _FlatAction.archive:
        await moderate(
          context,
          ref,
          () => repo.setFlatArchived(flat.id, archived: true),
        );
      case _FlatAction.reopen:
        await moderate(
          context,
          ref,
          () => repo.setFlatArchived(flat.id, archived: false),
        );
      case _FlatAction.delete:
        final confirmed = await confirmAction(
          context,
          title: l10n.adminDeleteFlatTitle(flat.title),
          message: l10n.adminDeleteFlatBody,
          action: l10n.coreDelete,
        );
        if (!confirmed || !context.mounted) return;
        await moderate(context, ref, () => repo.deleteFlat(flat.id));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return PopupMenuButton<_FlatAction>(
      tooltip: l10n.adminActions,
      onSelected: (action) => _run(context, ref, action),
      itemBuilder: (context) => [
        if (flat.isArchived)
          PopupMenuItem(
            value: _FlatAction.reopen,
            child: Text(l10n.adminReopen),
          )
        else
          PopupMenuItem(
            value: _FlatAction.archive,
            child: Text(l10n.adminArchive),
          ),
        PopupMenuItem(
          value: _FlatAction.delete,
          child: Text(l10n.coreDelete, style: TextStyle(color: colors.error)),
        ),
      ],
    );
  }
}

class _FlatTile extends StatelessWidget {
  const _FlatTile(this.flat, {required this.today});

  final AdminFlat flat;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(flat.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Text(
            '${flat.ownerName ?? l10n.adminNoOwner} · '
            '${l10n.adminMemberCount(flat.memberCount)} '
            '· ${l10n.expensesStatsExpenseCount(flat.expenseCount)}',
          ),
          _status(flat, today, l10n),
        ],
      ),
      trailing: _FlatMenu(flat),
    );
  }
}

class _FlatsTable extends StatelessWidget {
  const _FlatsTable(this.flats, {required this.today});

  final List<AdminFlat> flats;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dates = adminDateFormat;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: [
          DataColumn(label: Text(l10n.adminColumnFlat)),
          DataColumn(label: Text(l10n.adminColumnOwner)),
          DataColumn(label: Text(l10n.adminColumnMembers), numeric: true),
          DataColumn(label: Text(l10n.adminColumnExpenses), numeric: true),
          DataColumn(label: Text(l10n.adminColumnAmount), numeric: true),
          DataColumn(label: Text(l10n.adminColumnPeriod)),
          DataColumn(label: Text(l10n.adminColumnStatus)),
          const DataColumn(label: Text('')),
        ],
        rows: [
          for (final flat in flats)
            DataRow(
              cells: [
                DataCell(Text(flat.title)),
                DataCell(Text(flat.ownerName ?? l10n.adminNoOwner)),
                DataCell(Text('${flat.memberCount}')),
                DataCell(Text('${flat.expenseCount}')),
                DataCell(Text(formatCents(flat.expenseCents))),
                DataCell(
                  Text(
                    '${dates.format(flat.startDate)} – '
                    '${dates.format(flat.endDate)}',
                  ),
                ),
                DataCell(_status(flat, today, l10n)),
                DataCell(_FlatMenu(flat)),
              ],
            ),
        ],
      ),
    );
  }
}
