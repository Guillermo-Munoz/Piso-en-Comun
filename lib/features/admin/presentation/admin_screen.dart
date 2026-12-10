import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/error_messages.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/widgets/async_content.dart';
import '../domain/admin.dart';
import 'admin_providers.dart';

/// The app administrator's section: totals, every user and every flat, with
/// blocking and flat moderation. The server refuses all of it to anyone else.
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isAppAdminProvider);
    return switch (isAdmin) {
      AsyncData(value: true) => const _AdminTabs(),
      AsyncData() => Scaffold(
        appBar: AppBar(title: const Text('Administración')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Esta sección es solo para la administración de la app.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
      _ => Scaffold(
        appBar: AppBar(title: const Text('Administración')),
        body: AsyncContent(
          value: isAdmin,
          onRetry: () => ref.invalidate(isAppAdminProvider),
          builder: (_) => const SizedBox.shrink(),
        ),
      ),
    };
  }
}

class _AdminTabs extends StatelessWidget {
  const _AdminTabs();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Administración'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(kTextTabBarHeight),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: readableContentWidth,
                ),
                child: const TabBar(
                  tabs: [
                    Tab(text: 'Resumen'),
                    Tab(text: 'Usuarios'),
                    Tab(text: 'Pisos'),
                  ],
                ),
              ),
            ),
          ),
        ),
        body: const TabBarView(
          children: [_OverviewTab(), _UsersTab(), _FlatsTab()],
        ),
      ),
    );
  }
}

class _OverviewTab extends ConsumerWidget {
  const _OverviewTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncContent(
      value: ref.watch(adminOverviewProvider),
      onRetry: () => ref.invalidate(adminOverviewProvider),
      builder: (overview) => ListView(
        padding: centeredPadding(context, top: 20, bottom: 40),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _Stat('Usuarios', overview.users, Icons.people_outline),
              _Stat('Bloqueados', overview.blockedUsers, Icons.block),
              _Stat('Pisos', overview.flats, Icons.home_outlined),
              _Stat(
                'Archivados',
                overview.archivedFlats,
                Icons.inventory_2_outlined,
              ),
              _Stat('Gastos', overview.expenses, Icons.receipt_long_outlined),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.icon);

  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      key: ValueKey('stat-$label'),
      width: 160,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(height: 12),
              Text('$value', style: theme.textTheme.headlineMedium),
              Text(label, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}

/// Runs a moderation action, refreshes the lists and the totals, and shows
/// the server's reason when it refuses.
Future<void> _moderate(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function() action,
) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
  } catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(userMessageFor(error))));
  } finally {
    ref
      ..invalidate(adminUsersProvider)
      ..invalidate(adminFlatsProvider)
      ..invalidate(adminOverviewProvider);
  }
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  bool destructive = false,
}) async {
  final colors = Theme.of(context).colorScheme;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: colors.error,
                  foregroundColor: colors.onError,
                )
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

class _UsersTab extends ConsumerWidget {
  const _UsersTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncContent(
      value: ref.watch(adminUsersProvider),
      onRetry: () => ref.invalidate(adminUsersProvider),
      builder: (users) => ListView(
        padding: centeredPadding(context, side: 0, top: 8, bottom: 40),
        children: [for (final user in users) _UserTile(user)],
      ),
    );
  }
}

class _UserTile extends ConsumerWidget {
  const _UserTile(this.user);

  final AdminUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final flats = user.flatCount == 1 ? '1 piso' : '${user.flatCount} pisos';
    return ListTile(
      leading: Icon(
        user.isBlocked ? Icons.block : Icons.person_outline,
        color: user.isBlocked ? colors.error : null,
      ),
      title: Text(user.displayName),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${user.email} · $flats'),
          if (user.isBlocked)
            Text('Bloqueado', style: TextStyle(color: colors.error)),
        ],
      ),
      trailing: user.isAdmin
          ? const Chip(label: Text('Admin'))
          : TextButton(
              onPressed: () => _toggleBlock(context, ref),
              child: Text(user.isBlocked ? 'Desbloquear' : 'Bloquear'),
            ),
    );
  }

  Future<void> _toggleBlock(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(adminRepositoryProvider);
    if (user.isBlocked) {
      return _moderate(
        context,
        ref,
        () => repo.setUserBlocked(user.id, blocked: false),
      );
    }
    final confirmed = await _confirm(
      context,
      title: '¿Bloquear a ${user.displayName}?',
      message:
          'No podrá iniciar sesión ni abrir sus pisos hasta que lo '
          'desbloquees. Sus datos se conservan.',
      action: 'Bloquear',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await _moderate(
      context,
      ref,
      () => repo.setUserBlocked(user.id, blocked: true),
    );
  }
}

class _FlatsTab extends ConsumerWidget {
  const _FlatsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncContent(
      value: ref.watch(adminFlatsProvider),
      onRetry: () => ref.invalidate(adminFlatsProvider),
      builder: (flats) => ListView(
        padding: centeredPadding(context, side: 0, top: 8, bottom: 40),
        children: [for (final flat in flats) _FlatTile(flat)],
      ),
    );
  }
}

enum _FlatAction { archive, reopen, delete }

class _FlatTile extends ConsumerWidget {
  const _FlatTile(this.flat);

  final AdminFlat flat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final owner = flat.ownerName ?? 'sin dueño';
    final members = flat.memberCount == 1
        ? '1 miembro'
        : '${flat.memberCount} miembros';
    return ListTile(
      leading: Icon(
        flat.isArchived ? Icons.inventory_2_outlined : Icons.home_outlined,
      ),
      title: Text(flat.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Dueño: $owner · $members'),
          if (flat.isArchived)
            Text('Archivado', style: TextStyle(color: colors.onSurfaceVariant)),
        ],
      ),
      trailing: PopupMenuButton<_FlatAction>(
        tooltip: 'Acciones',
        onSelected: (action) => _run(context, ref, action),
        itemBuilder: (context) => [
          if (flat.isArchived)
            const PopupMenuItem(
              value: _FlatAction.reopen,
              child: Text('Reabrir'),
            )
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
      ),
    );
  }

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    _FlatAction action,
  ) async {
    final repo = ref.read(adminRepositoryProvider);
    switch (action) {
      case _FlatAction.archive:
        await _moderate(
          context,
          ref,
          () => repo.setFlatArchived(flat.id, archived: true),
        );
      case _FlatAction.reopen:
        await _moderate(
          context,
          ref,
          () => repo.setFlatArchived(flat.id, archived: false),
        );
      case _FlatAction.delete:
        final confirmed = await _confirm(
          context,
          title: '¿Eliminar «${flat.title}»?',
          message:
              'Se borran el piso, sus miembros, gastos, agenda, averías '
              'y documentos. No se puede deshacer.',
          action: 'Eliminar',
          destructive: true,
        );
        if (!confirmed || !context.mounted) return;
        await _moderate(context, ref, () => repo.deleteFlat(flat.id));
    }
  }
}
