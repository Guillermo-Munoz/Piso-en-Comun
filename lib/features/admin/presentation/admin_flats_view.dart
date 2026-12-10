import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/widgets/async_content.dart';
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
                hint: 'Buscar por piso o dueño',
                onSearch: (q) => setState(() => _query = q),
                filters: [
                  chip(_FlatFilter.all, 'Todos (${flats.length})'),
                  chip(
                    _FlatFilter.active,
                    'Activos (${count(AdminFlatState.active)})',
                  ),
                  chip(
                    _FlatFilter.upcoming,
                    'Próximos (${count(AdminFlatState.upcoming)})',
                  ),
                  chip(
                    _FlatFilter.archived,
                    'Archivados (${count(AdminFlatState.archived)})',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (shown.isEmpty)
                const EmptyListMessage('Ningún piso coincide.')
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

Widget _status(AdminFlat flat, DateTime today) => switch (flat.stateOn(today)) {
  AdminFlatState.active => const StatusLabel('Activo', tone: StatusTone.good),
  AdminFlatState.upcoming => const StatusLabel(
    'Próximo',
    tone: StatusTone.info,
  ),
  AdminFlatState.archived => const StatusLabel('Archivado'),
};

String _members(int n) => n == 1 ? '1 miembro' : '$n miembros';
String _expenses(int n) => n == 1 ? '1 gasto' : '$n gastos';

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
          title: '¿Eliminar «${flat.title}»?',
          message:
              'Se borran el piso, sus miembros, gastos, agenda, averías y '
              'documentos. No se puede deshacer.',
          action: 'Eliminar',
        );
        if (!confirmed || !context.mounted) return;
        await moderate(context, ref, () => repo.deleteFlat(flat.id));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    return PopupMenuButton<_FlatAction>(
      tooltip: 'Acciones',
      onSelected: (action) => _run(context, ref, action),
      itemBuilder: (context) => [
        if (flat.isArchived)
          const PopupMenuItem(value: _FlatAction.reopen, child: Text('Reabrir'))
        else
          const PopupMenuItem(
            value: _FlatAction.archive,
            child: Text('Archivar'),
          ),
        PopupMenuItem(
          value: _FlatAction.delete,
          child: Text('Eliminar', style: TextStyle(color: colors.error)),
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
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(flat.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Text(
            '${flat.ownerName ?? 'Sin dueño'} · ${_members(flat.memberCount)} '
            '· ${_expenses(flat.expenseCount)}',
          ),
          _status(flat, today),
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
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Piso')),
          DataColumn(label: Text('Dueño')),
          DataColumn(label: Text('Miembros'), numeric: true),
          DataColumn(label: Text('Gastos'), numeric: true),
          DataColumn(label: Text('Importe'), numeric: true),
          DataColumn(label: Text('Periodo')),
          DataColumn(label: Text('Estado')),
          DataColumn(label: Text('')),
        ],
        rows: [
          for (final flat in flats)
            DataRow(
              cells: [
                DataCell(Text(flat.title)),
                DataCell(Text(flat.ownerName ?? 'Sin dueño')),
                DataCell(Text('${flat.memberCount}')),
                DataCell(Text('${flat.expenseCount}')),
                DataCell(Text(formatCents(flat.expenseCents))),
                DataCell(
                  Text(
                    '${adminDateFormat.format(flat.startDate)} – '
                    '${adminDateFormat.format(flat.endDate)}',
                  ),
                ),
                DataCell(_status(flat, today)),
                DataCell(_FlatMenu(flat)),
              ],
            ),
        ],
      ),
    );
  }
}
