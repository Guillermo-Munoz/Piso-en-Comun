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
import '../../../l10n/l10n.dart';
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
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.issuesDeleteTitle),
        content: Text(l10n.issuesDeleteMessage(issue.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.coreCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.coreDelete),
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
    final l10n = context.l10n;
    final issues = ref.watch(issuesProvider(widget.flatId));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.issuesDetailTitle)),
      body: AsyncContent(
        value: issues,
        onRetry: () => ref.invalidate(issuesProvider(widget.flatId)),
        builder: (list) {
          final issue = list.where((i) => i.id == widget.issueId).firstOrNull;
          if (issue == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.issuesNotFound, textAlign: TextAlign.center),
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
    final l10n = context.l10n;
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
                  semanticLabel: l10n.issuesPhotoOf(issue.title),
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
          l10n.issuesReportedBy(
            names[issue.createdBy] ?? '…',
            formatDate(issue.createdAt),
          ),
          style: textTheme.bodyMedium,
        ),
        if (issue.isFixed && issue.fixedAt != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              l10n.issuesFixedOn(
                formatDate(issue.fixedAt!),
                names[issue.fixedBy] ?? '…',
              ),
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
              label: Text(l10n.issuesMarkPending),
            )
          else
            FilledButton.icon(
              onPressed: _busy ? null : () => _setFixed(issue, true),
              icon: const Icon(Icons.check),
              label: Text(l10n.issuesMarkFixed),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _scheduleTechnician(issue),
            icon: const Icon(Icons.event_outlined),
            label: Text(l10n.issuesScheduleTechnician),
          ),
        ],
        if (canDelete) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _busy ? null : () => _delete(issue),
            icon: const Icon(Icons.delete_outline),
            label: Text(l10n.coreDelete),
          ),
        ],
      ],
    );
  }
}
