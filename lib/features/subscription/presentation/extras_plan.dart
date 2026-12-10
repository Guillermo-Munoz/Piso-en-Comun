import 'package:flutter/material.dart';

import '../../../l10n/l10n.dart';

/// What the Extras subscription includes today and what is planned next.
/// The planned items are marked as coming soon, so nobody pays for them
/// thinking they are already there.
class ExtrasPlan extends StatelessWidget {
  const ExtrasPlan({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.extrasPlanTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            _Badge(label: l10n.extrasPlanIncluded, color: colors.primary),
            _Feature(
              icon: Icons.task_alt,
              title: l10n.extrasPlanClosingTitle,
              body: l10n.extrasPlanClosingBody,
            ),
            const SizedBox(height: 8),
            _Badge(
              label: l10n.extrasPlanComingSoon,
              color: colors.onSurfaceVariant,
            ),
            _Feature(
              icon: Icons.document_scanner_outlined,
              title: l10n.extrasPlanReceiptsTitle,
              body: l10n.extrasPlanReceiptsBody,
              soon: true,
            ),
            _Feature(
              icon: Icons.notifications_active_outlined,
              title: l10n.extrasPlanRemindersTitle,
              body: l10n.extrasPlanRemindersBody,
              soon: true,
            ),
            _Feature(
              icon: Icons.swap_horiz,
              title: l10n.extrasPlanSettleTitle,
              body: l10n.extrasPlanSettleBody,
              soon: true,
            ),
            _Feature(
              icon: Icons.groups_outlined,
              title: l10n.extrasPlanPerFlatTitle,
              body: l10n.extrasPlanPerFlatBody,
              soon: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color),
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({
    required this.icon,
    required this.title,
    required this.body,
    this.soon = false,
  });

  final IconData icon;
  final String title;
  final String body;

  /// Planned, not available yet: drawn quieter than what is included.
  final bool soon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        icon,
        color: soon ? colors.onSurfaceVariant : colors.primary,
      ),
      title: Text(title),
      subtitle: Text(body),
    );
  }
}
