import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/glow.dart';
import '../../flats/presentation/flats_providers.dart';
import '../../../l10n/l10n.dart';
import '../domain/issue.dart';
import 'issue_widgets.dart';
import 'issues_providers.dart';

/// The flat's breakdowns: each one a note pinned by its reporter's magnet,
/// with its photo. Pending ones first.
class IssuesScreen extends ConsumerWidget {
  const IssuesScreen({super.key, required this.flatId});

  final String flatId;

  void _reload(WidgetRef ref) => ref.invalidate(issuesProvider(flatId));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final issues = ref.watch(issuesProvider(flatId));
    final canReport =
        ref.watch(flatProvider(flatId)).value?.permissions.canCreateContent ??
        false;
    final members = ref.watch(flatMembersProvider(flatId)).value ?? const [];
    final names = {for (final m in members) m.userId: m.displayName};
    final memberColors = GlowColors.of(context).memberColorsFor(members);
    void report() => context.push('/flats/$flatId/issues/new');

    return Scaffold(
      appBar: AppBar(title: Text(l10n.issuesTitle)),
      // An empty list offers the same action in its centre instead.
      floatingActionButton: canReport && (issues.value?.isNotEmpty ?? false)
          ? GlowButton(
              onPressed: report,
              icon: Icons.add_a_photo_outlined,
              label: l10n.issuesReport,
            )
          : null,
      body: AsyncContent(
        value: issues,
        onRetry: () => _reload(ref),
        builder: (list) => RefreshIndicator(
          onRefresh: () {
            _reload(ref);
            return ref.read(issuesProvider(flatId).future);
          },
          child: list.isEmpty
              ? EmptyState(
                  icon: Icons.handyman_outlined,
                  message: l10n.issuesEmpty,
                  actionLabel: canReport ? l10n.issuesReport : null,
                  onAction: canReport ? report : null,
                )
              : ListView(
                  padding: centeredPadding(context, top: 8, bottom: 112),
                  children: [
                    for (final (index, issue) in list.indexed)
                      Entrance(
                        key: ValueKey(issue.id),
                        index: index,
                        child: _IssueRow(
                          issue: issue,
                          reporter: names[issue.createdBy] ?? '…',
                          memberColor:
                              memberColors[issue.createdBy] ??
                              Theme.of(context).colorScheme.outline,
                          onTap: () =>
                              context.push('/flats/$flatId/issues/${issue.id}'),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _IssueRow extends StatelessWidget {
  const _IssueRow({
    required this.issue,
    required this.reporter,
    required this.memberColor,
    required this.onTap,
  });

  final FlatIssue issue;
  final String reporter;
  final Color memberColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AuthorRow(
      memberColor: memberColor,
      author: reporter,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox.square(
                dimension: 64,
                child: IssuePhoto(path: issue.photoPath),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    issue.title,
                    style: textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$reporter · ${formatDate(issue.createdAt)}',
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  IssueStatusLabel(status: issue.status),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
