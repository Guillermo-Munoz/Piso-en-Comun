import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/photos/remote_photo.dart';
import '../../../l10n/l10n.dart';
import '../domain/issue.dart';
import 'issues_providers.dart';

String issueStatusLabel(IssueStatus status, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (status) {
    IssueStatus.pending => t.issuesStatusPending,
    IssueStatus.fixed => t.issuesStatusFixed,
  };
}

/// "Pendiente" in the debit tomato, "Arreglada" in the credit mint, with an
/// icon so the status does not depend on colour alone.
class IssueStatusLabel extends StatelessWidget {
  const IssueStatusLabel({super.key, required this.status});

  final IssueStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (background, foreground, icon) = switch (status) {
      IssueStatus.pending => (
        colors.errorContainer,
        colors.onErrorContainer,
        Icons.build_circle_outlined,
      ),
      IssueStatus.fixed => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
        Icons.check_circle_outline,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: foreground),
            const SizedBox(width: 4),
            Text(
              issueStatusLabel(status, context.l10n),
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: foreground),
            ),
          ],
        ),
      ),
    );
  }
}

/// The breakdown's photo through a signed URL kept by
/// [issuePhotoUrlProvider], or a wrench when it has none.
class IssuePhoto extends ConsumerWidget {
  const IssuePhoto({
    super.key,
    required this.path,
    this.fit = BoxFit.cover,
    this.semanticLabel,
  });

  final String? path;
  final BoxFit fit;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = this.path;
    if (path == null) {
      final colors = Theme.of(context).colorScheme;
      return ColoredBox(
        color: colors.surfaceContainerHighest,
        child: Center(
          child: Icon(Icons.handyman_outlined, color: colors.onSurfaceVariant),
        ),
      );
    }
    return RemotePhoto(
      url: ref.watch(issuePhotoUrlProvider(path)).value,
      fit: fit,
      semanticLabel: semanticLabel,
    );
  }
}
