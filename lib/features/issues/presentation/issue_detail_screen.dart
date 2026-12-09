import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/adaptive_layout.dart';
import '../../../core/errors/error_view.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/widgets/async_content.dart';
import '../../agenda/domain/activity.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../flats/presentation/flats_providers.dart';
import '../domain/issue.dart';
import 'issue_widgets.dart';
import 'issues_providers.dart';

/// One breakdown: its photo, what happened, who reported it and its status,
/// with the actions the viewer's role allows.
class IssueDetailScreen extends ConsumerStatefulWidget {
  const IssueDetailScreen({
    super.key,
    required this.flatId,
    required this.issueId,
  });

  final String flatId;
  final String issueId;

  @override
  ConsumerState<IssueDetailScreen> createState() => _IssueDetailScreenState();
}

class _IssueDetailScreenState extends ConsumerState<IssueDetailScreen> {
  bool _busy = false;

  void _show(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _setFixed(FlatIssue issue, bool fixed) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(issuesRepositoryProvider).setFixed(issue, fixed);
      ref.invalidate(issuesProvider(widget.flatId));
      await ref.read(issuesProvider(widget.flatId).future);
    } catch (error) {
      if (mounted) _show(userMessageFor(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(FlatIssue issue) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar la avería?'),
        content: Text(
          '«${issue.title}» y su foto dejarán de estar disponibles.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false) || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(issuesRepositoryProvider).delete(issue);
      if (!mounted) return;
      context.pop();
      ref.invalidate(issuesProvider(widget.flatId));
    } catch (error) {
      if (mounted) {
        setState(() => _busy = false);
        _show(userMessageFor(error));
      }
    }
  }

  void _scheduleTechnician(FlatIssue issue) => context.push(
    Uri(
      path: '/flats/${widget.flatId}/agenda/new',
      queryParameters: {
        'title': issue.title,
        'category': ActivityCategory.technician.dbValue,
      },
    ).toString(),
  );

  @override
  Widget build(BuildContext context) {
    final issues = ref.watch(issuesProvider(widget.flatId));
    return Scaffold(
      appBar: AppBar(title: const Text('Avería')),
      body: AsyncContent(
        value: issues,
        onRetry: () => ref.invalidate(issuesProvider(widget.flatId)),
        builder: (list) {
          final issue = list.where((i) => i.id == widget.issueId).firstOrNull;
          if (issue == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Esta avería ya no existe o no tienes acceso.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return _details(context, issue);
        },
      ),
    );
  }

  Widget _details(BuildContext context, FlatIssue issue) {
    final textTheme = Theme.of(context).textTheme;
    final permissions = ref
        .watch(flatProvider(widget.flatId))
        .value
        ?.permissions;
    final members =
        ref.watch(flatMembersProvider(widget.flatId)).value ?? const [];
    final names = {for (final m in members) m.userId: m.displayName};
    final userId = ref.watch(currentUserProvider)?.id ?? '';
    final canWrite = permissions?.canCreateContent ?? false;
    final canDelete =
        permissions?.canEditItem(createdBy: issue.createdBy, userId: userId) ??
        false;

    return ListView(
      padding: centeredPadding(context, top: 8, bottom: 32),
      children: [
        if (issue.photoPath != null) ...[
          // The whole photo, letterboxed, at a height that leaves the
          // title and actions in view.
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: ColoredBox(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: SizedBox(
                height: 280,
                width: double.infinity,
                child: IssuePhoto(
                  path: issue.photoPath,
                  fit: BoxFit.contain,
                  semanticLabel: 'Foto de ${issue.title}',
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        Text(issue.title, style: textTheme.headlineSmall),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: IssueStatusLabel(status: issue.status),
        ),
        const SizedBox(height: 12),
        Text(
          'Avisó ${names[issue.createdBy] ?? '…'} el '
          '${formatDate(issue.createdAt)}',
          style: textTheme.bodyMedium,
        ),
        if (issue.isFixed && issue.fixedAt != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Arreglada el ${formatDate(issue.fixedAt!)} por '
              '${names[issue.fixedBy] ?? '…'}',
              style: textTheme.bodyMedium,
            ),
          ),
        if (issue.description case final description?) ...[
          const SizedBox(height: 16),
          Text(description, style: textTheme.bodyLarge),
        ],
        if (canWrite) ...[
          const SizedBox(height: 24),
          if (issue.isFixed)
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _setFixed(issue, false),
              icon: const Icon(Icons.undo),
              label: const Text('Volver a pendiente'),
            )
          else
            FilledButton.icon(
              onPressed: _busy ? null : () => _setFixed(issue, true),
              icon: const Icon(Icons.check),
              label: const Text('Marcar como arreglada'),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _scheduleTechnician(issue),
            icon: const Icon(Icons.event_outlined),
            label: const Text('Programar visita del técnico'),
          ),
        ],
        if (canDelete) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _busy ? null : () => _delete(issue),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Eliminar'),
          ),
        ],
      ],
    );
  }
}
