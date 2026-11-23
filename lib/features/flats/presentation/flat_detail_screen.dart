import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/error_view.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/widgets/async_content.dart';
import '../domain/flat.dart';
import 'flat_labels.dart';
import 'flats_providers.dart';

class FlatDetailScreen extends ConsumerWidget {
  const FlatDetailScreen({super.key, required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flat = ref.watch(flatProvider(flatId));
    return switch (flat) {
      AsyncValue(value: final MyFlat value) => _FlatDetail(
        myFlat: value,
        refreshError: staleError(flat),
        onRetry: () => ref.invalidate(flatProvider(flatId)),
      ),
      AsyncError(:final error) => Scaffold(
        appBar: AppBar(title: const Text('Piso')),
        body: ErrorView(
          error: error,
          onRetry: () => ref.invalidate(flatProvider(flatId)),
        ),
      ),
      _ => Scaffold(
        appBar: AppBar(title: const Text('Piso')),
        body: const Center(child: CircularProgressIndicator()),
      ),
    };
  }
}

enum _FlatAction { edit, archive, reactivate }

class _FlatDetail extends ConsumerStatefulWidget {
  const _FlatDetail({
    required this.myFlat,
    required this.refreshError,
    required this.onRetry,
  });

  final MyFlat myFlat;

  /// Set when the last reload failed and the data shown may be stale.
  final Object? refreshError;
  final VoidCallback onRetry;

  @override
  ConsumerState<_FlatDetail> createState() => _FlatDetailState();
}

class _FlatDetailState extends ConsumerState<_FlatDetail> {
  bool _busy = false;

  Flat get _flat => widget.myFlat.flat;

  Future<void> _setArchived(bool archived) async {
    if (_busy) return;
    if (archived && !await _confirmArchive()) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(flatsRepositoryProvider)
          .setArchived(flatId: _flat.id, archived: archived);
      if (!mounted) return;
      refreshFlat(ref, _flat.id);
      _showMessage(archived ? 'Piso archivado.' : 'Piso reactivado.');
    } catch (error) {
      if (mounted) _showMessage(userMessageFor(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirmArchive() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Archivar el piso?'),
        content: const Text(
          'Los miembros podrán seguir consultando la agenda, los recibos y el '
          'balance, pero nadie podrá hacer cambios hasta que lo reactives.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Archivar'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  void _showMessage(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final permissions = widget.myFlat.permissions;
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_flat.title),
        actions: [
          if (permissions.canArchive)
            PopupMenuButton<_FlatAction>(
              enabled: !_busy,
              onSelected: (action) => switch (action) {
                _FlatAction.edit => context.push('/flats/${_flat.id}/edit'),
                _FlatAction.archive => _setArchived(true),
                _FlatAction.reactivate => _setArchived(false),
              },
              itemBuilder: (context) => [
                if (permissions.canEditFlat)
                  const PopupMenuItem(
                    value: _FlatAction.edit,
                    child: Text('Editar datos'),
                  ),
                if (_flat.isArchived)
                  const PopupMenuItem(
                    value: _FlatAction.reactivate,
                    child: Text('Reactivar piso'),
                  )
                else
                  const PopupMenuItem(
                    value: _FlatAction.archive,
                    child: Text('Archivar piso'),
                  ),
              ],
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(flatProvider(_flat.id).future),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.refreshError case final error?)
              StaleDataBanner(error: error, onRetry: widget.onRetry),
            if (_flat.isArchived)
              Card(
                color: colors.secondaryContainer,
                child: const ListTile(
                  leading: Icon(Icons.inventory_2_outlined),
                  title: Text('Piso archivado'),
                  subtitle: Text('Solo se puede consultar.'),
                ),
              ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_flat.address, style: textTheme.bodyLarge),
                    const SizedBox(height: 4),
                    Text(formatDateRange(_flat.startDate, _flat.endDate)),
                    if (_flat.description case final description?
                        when description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(description),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      'Tu rol: ${roleLabel(widget.myFlat.role)}',
                      style: textTheme.labelLarge,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            _SectionTile(
              icon: Icons.event_note_outlined,
              title: 'Agenda',
              onTap: () => context.push('/flats/${_flat.id}/agenda'),
            ),
            _SectionTile(
              icon: Icons.receipt_long_outlined,
              title: 'Gastos',
              onTap: () => context.push('/flats/${_flat.id}/expenses'),
            ),
            _SectionTile(
              icon: Icons.folder_outlined,
              title: 'Documentos',
              onTap: () => context.push('/flats/${_flat.id}/documents'),
            ),
            _SectionTile(
              icon: Icons.group_outlined,
              title: 'Miembros',
              onTap: () => context.push('/flats/${_flat.id}/members'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTile extends StatelessWidget {
  const _SectionTile({required this.icon, required this.title, this.onTap});

  final IconData icon;
  final String title;

  /// Null while the section is not built yet.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: onTap == null ? const Text('Próximamente') : null,
        trailing: onTap == null ? null : const Icon(Icons.chevron_right),
        enabled: onTap != null,
        onTap: onTap,
      ),
    );
  }
}
