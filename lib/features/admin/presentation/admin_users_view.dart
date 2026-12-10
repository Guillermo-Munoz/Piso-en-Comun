import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/async_content.dart';
import '../../../l10n/l10n.dart';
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
        final l10n = context.l10n;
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
                hint: l10n.adminUsersSearch,
                onSearch: (q) => setState(() => _query = q),
                filters: [
                  chip(_UserFilter.all, l10n.adminFilterAll(users.length)),
                  chip(
                    _UserFilter.active,
                    l10n.adminFilterActive(users.length - blocked),
                  ),
                  chip(_UserFilter.blocked, l10n.adminFilterBlocked(blocked)),
                ],
              ),
              const SizedBox(height: 16),
              if (shown.isEmpty)
                EmptyListMessage(l10n.adminUsersNoMatch)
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
  final l10n = context.l10n;
  final confirmed = await confirmAction(
    context,
    title: l10n.adminBlockTitle(user.displayName),
    message: l10n.adminBlockBody,
    action: l10n.adminBlock,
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
  final l10n = context.l10n;
  final confirmed = await confirmAction(
    context,
    title: l10n.adminDeleteUserTitle(user.displayName),
    message: l10n.adminDeleteUserBody,
    action: l10n.adminDeleteAccount,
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
    final l10n = context.l10n;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton(
          onPressed: () => _toggleBlock(context, ref, user),
          child: Text(user.isBlocked ? l10n.adminUnblock : l10n.adminBlock),
        ),
        IconButton(
          tooltip: l10n.adminDeleteAccount,
          color: Theme.of(context).colorScheme.error,
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _delete(context, ref, user),
        ),
      ],
    );
  }
}

Widget _status(AdminUser user, AppLocalizations l10n) => user.isAdmin
    ? StatusLabel(l10n.adminStatusAdmin, tone: StatusTone.info)
    : user.isBlocked
    ? StatusLabel(l10n.adminStatusBlocked, tone: StatusTone.danger)
    : StatusLabel(l10n.adminStatusActive, tone: StatusTone.good);

class _UserTile extends ConsumerWidget {
  const _UserTile(this.user);

  final AdminUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(user.displayName),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Text('${user.email} · ${l10n.adminFlatCount(user.flatCount)}'),
          _status(user, l10n),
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
    final l10n = context.l10n;
    final dates = adminDateFormat;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: [
          DataColumn(label: Text(l10n.adminColumnName)),
          DataColumn(label: Text(l10n.authEmailLabel)),
          DataColumn(label: Text(l10n.adminSectionFlats), numeric: true),
          DataColumn(label: Text(l10n.adminColumnJoined)),
          DataColumn(label: Text(l10n.adminColumnLastSignIn)),
          DataColumn(label: Text(l10n.adminColumnStatus)),
          const DataColumn(label: Text('')),
        ],
        rows: [
          for (final user in users)
            DataRow(
              cells: [
                DataCell(Text(user.displayName)),
                DataCell(Text(user.email)),
                DataCell(Text('${user.flatCount}')),
                DataCell(Text(dates.format(user.createdAt))),
                DataCell(
                  Text(
                    user.lastSignInAt == null
                        ? l10n.adminNever
                        : dates.format(user.lastSignInAt!),
                  ),
                ),
                DataCell(_status(user, l10n)),
                DataCell(_UserActions(user)),
              ],
            ),
        ],
      ),
    );
  }
}
