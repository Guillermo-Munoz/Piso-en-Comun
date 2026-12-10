import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/async_content.dart';
import '../domain/admin.dart';
import 'admin_common.dart';
import 'admin_providers.dart';

enum _UserFilter { all, active, blocked }

/// Every account, searchable and filterable, with block and unblock.
class AdminUsersView extends ConsumerStatefulWidget {
  const AdminUsersView({super.key});

  @override
  ConsumerState<AdminUsersView> createState() => _AdminUsersViewState();
}

class _AdminUsersViewState extends ConsumerState<AdminUsersView> {
  String _query = '';
  _UserFilter _filter = _UserFilter.all;

  bool _matches(AdminUser u) {
    final q = _query.trim().toLowerCase();
    final byText =
        q.isEmpty ||
        u.displayName.toLowerCase().contains(q) ||
        u.email.toLowerCase().contains(q);
    final byFilter = switch (_filter) {
      _UserFilter.all => true,
      _UserFilter.active => !u.isBlocked,
      _UserFilter.blocked => u.isBlocked,
    };
    return byText && byFilter;
  }

  @override
  Widget build(BuildContext context) {
    return AsyncContent(
      value: ref.watch(adminUsersProvider),
      onRetry: () => ref.invalidate(adminUsersProvider),
      builder: (users) {
        final blocked = users.where((u) => u.isBlocked).length;
        final shown = users.where(_matches).toList();
        final wide = MediaQuery.sizeOf(context).width >= 840;
        FilterChip chip(_UserFilter f, String label) => FilterChip(
          label: Text(label),
          selected: _filter == f,
          onSelected: (_) => setState(() => _filter = f),
        );
        return RefreshIndicator(
          onRefresh: () => ref.refresh(adminUsersProvider.future),
          child: ListView(
            padding: adminPadding(context),
            children: [
              ListToolbar(
                hint: 'Buscar por nombre o correo',
                onSearch: (q) => setState(() => _query = q),
                filters: [
                  chip(_UserFilter.all, 'Todos (${users.length})'),
                  chip(
                    _UserFilter.active,
                    'Activos (${users.length - blocked})',
                  ),
                  chip(_UserFilter.blocked, 'Bloqueados ($blocked)'),
                ],
              ),
              const SizedBox(height: 16),
              if (shown.isEmpty)
                const EmptyListMessage('Ningún usuario coincide.')
              else if (wide)
                _UsersTable(shown)
              else
                for (final user in shown) _UserTile(user),
            ],
          ),
        );
      },
    );
  }
}

Future<void> _toggleBlock(
  BuildContext context,
  WidgetRef ref,
  AdminUser user,
) async {
  final repo = ref.read(adminRepositoryProvider);
  if (user.isBlocked) {
    return moderate(
      context,
      ref,
      () => repo.setUserBlocked(user.id, blocked: false),
    );
  }
  final confirmed = await confirmAction(
    context,
    title: '¿Bloquear a ${user.displayName}?',
    message:
        'No podrá iniciar sesión ni abrir sus pisos hasta que lo '
        'desbloquees. Sus datos se conservan.',
    action: 'Bloquear',
  );
  if (!confirmed || !context.mounted) return;
  await moderate(
    context,
    ref,
    () => repo.setUserBlocked(user.id, blocked: true),
  );
}

Future<void> _delete(
  BuildContext context,
  WidgetRef ref,
  AdminUser user,
) async {
  final confirmed = await confirmAction(
    context,
    title: '¿Eliminar la cuenta de ${user.displayName}?',
    message:
        'No podrá volver a entrar. Los pisos que comparte se quedan con sus '
        'compañeros y conservan sus gastos; los pisos donde está solo se '
        'borran. No se puede deshacer.',
    action: 'Eliminar cuenta',
  );
  if (!confirmed || !context.mounted) return;
  await moderate(
    context,
    ref,
    () => ref.read(adminRepositoryProvider).deleteUser(user.id),
  );
}

/// Block or unblock, then delete. Admin accounts get neither.
class _UserActions extends ConsumerWidget {
  const _UserActions(this.user);

  final AdminUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (user.isAdmin) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton(
          onPressed: () => _toggleBlock(context, ref, user),
          child: Text(user.isBlocked ? 'Desbloquear' : 'Bloquear'),
        ),
        IconButton(
          tooltip: 'Eliminar cuenta',
          color: Theme.of(context).colorScheme.error,
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _delete(context, ref, user),
        ),
      ],
    );
  }
}

Widget _status(AdminUser user) => user.isAdmin
    ? const StatusLabel('Admin', tone: StatusTone.info)
    : user.isBlocked
    ? const StatusLabel('Bloqueado', tone: StatusTone.danger)
    : const StatusLabel('Activo', tone: StatusTone.good);

String _flats(int n) => n == 1 ? '1 piso' : '$n pisos';

class _UserTile extends ConsumerWidget {
  const _UserTile(this.user);

  final AdminUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(user.displayName),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Text('${user.email} · ${_flats(user.flatCount)}'),
          _status(user),
        ],
      ),
      trailing: user.isAdmin ? null : _UserActions(user),
    );
  }
}

class _UsersTable extends ConsumerWidget {
  const _UsersTable(this.users);

  final List<AdminUser> users;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Nombre')),
          DataColumn(label: Text('Correo')),
          DataColumn(label: Text('Pisos'), numeric: true),
          DataColumn(label: Text('Alta')),
          DataColumn(label: Text('Último acceso')),
          DataColumn(label: Text('Estado')),
          DataColumn(label: Text('')),
        ],
        rows: [
          for (final user in users)
            DataRow(
              cells: [
                DataCell(Text(user.displayName)),
                DataCell(Text(user.email)),
                DataCell(Text('${user.flatCount}')),
                DataCell(Text(adminDateFormat.format(user.createdAt))),
                DataCell(
                  Text(
                    user.lastSignInAt == null
                        ? 'Nunca'
                        : adminDateFormat.format(user.lastSignInAt!),
                  ),
                ),
                DataCell(_status(user)),
                DataCell(_UserActions(user)),
              ],
            ),
        ],
      ),
    );
  }
}
