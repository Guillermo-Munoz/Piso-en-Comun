import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/async_content.dart';
import '../../../l10n/l10n.dart';
import '../domain/admin.dart';
import 'admin_common.dart';
import 'admin_providers.dart';

/// What happened, in words: «Bloqueó a Ana», «Eliminó «Piso Malasaña»».
String describeAudit(AuditEntry entry, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  final target = entry.targetLabel;
  return switch (entry.action) {
    'block_user' => t.adminAuditBlockUser(target),
    'unblock_user' => t.adminAuditUnblockUser(target),
    'delete_user' => t.adminAuditDeleteUser(target),
    'archive_flat' => t.adminAuditArchiveFlat(target),
    'reopen_flat' => t.adminAuditReopenFlat(target),
    'delete_flat' => t.adminAuditDeleteFlat(target),
    _ => entry.action,
  };
}

IconData auditIcon(String action) => switch (action) {
  'block_user' => Icons.block,
  'unblock_user' => Icons.lock_open,
  'delete_user' => Icons.person_remove_outlined,
  'archive_flat' => Icons.inventory_2_outlined,
  'reopen_flat' => Icons.unarchive_outlined,
  'delete_flat' => Icons.delete_outline,
  _ => Icons.history,
};

/// One line of the audit log.
class AuditTile extends StatelessWidget {
  const AuditTile(this.entry, {super.key});

  final AuditEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(auditIcon(entry.action)),
      title: Text(describeAudit(entry, l10n)),
      subtitle: Text(
        '${entry.actorName ?? l10n.adminDeletedAccount} · '
        '${adminDateTimeFormat.format(entry.at)}',
      ),
    );
  }
}

/// The moderation history, newest first.
class AdminActivityView extends ConsumerWidget {
  const AdminActivityView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncContent(
      value: ref.watch(adminAuditLogProvider),
      onRetry: () => ref.invalidate(adminAuditLogProvider),
      builder: (entries) => RefreshIndicator(
        onRefresh: () => ref.refresh(adminAuditLogProvider.future),
        child: ListView(
          padding: adminPadding(context),
          children: [
            if (entries.isEmpty)
              EmptyListMessage(context.l10n.adminNoModeration)
            else
              for (final entry in entries) AuditTile(entry),
          ],
        ),
      ),
    );
  }
}
