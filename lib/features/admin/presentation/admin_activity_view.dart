import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/async_content.dart';
import '../domain/admin.dart';
import 'admin_common.dart';
import 'admin_providers.dart';

/// What happened, in words: «Bloqueó a Ana», «Eliminó «Piso Malasaña»».
String describeAudit(AuditEntry entry) => switch (entry.action) {
  'block_user' => 'Bloqueó a ${entry.targetLabel}',
  'unblock_user' => 'Desbloqueó a ${entry.targetLabel}',
  'delete_user' => 'Eliminó la cuenta de ${entry.targetLabel}',
  'archive_flat' => 'Archivó «${entry.targetLabel}»',
  'reopen_flat' => 'Reabrió «${entry.targetLabel}»',
  'delete_flat' => 'Eliminó «${entry.targetLabel}»',
  _ => entry.action,
};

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
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(auditIcon(entry.action)),
      title: Text(describeAudit(entry)),
      subtitle: Text(
        '${entry.actorName ?? 'Cuenta eliminada'} · '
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
              const EmptyListMessage('Todavía no hay acciones de moderación.')
            else
              for (final entry in entries) AuditTile(entry),
          ],
        ),
      ),
    );
  }
}
