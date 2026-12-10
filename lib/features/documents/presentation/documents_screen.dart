import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/adaptive_layout.dart';
import '../../../core/errors/error_view.dart';
import '../../../core/formatting/dates.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/connection_recovery.dart';
import '../../../core/widgets/glow.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../flats/presentation/flats_providers.dart';
import '../../../l10n/l10n.dart';
import '../domain/document.dart';
import 'document_labels.dart';
import 'documents_providers.dart';

class DocumentsScreen extends ConsumerWidget {
  const DocumentsScreen({super.key, required this.flatId});

  final String flatId;

  void _reload(WidgetRef ref) => ref.invalidate(documentsProvider(flatId));

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    FlatDocument document,
  ) async {
    try {
      final url = await ref
          .read(documentsRepositoryProvider)
          .downloadUrl(document);
      await ref.read(urlOpenerProvider).open(url);
    } catch (error) {
      if (context.mounted) _show(context, userMessageFor(error));
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    FlatDocument document,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.documentsDeleteTitle),
        content: Text(l10n.documentsDeleteMessage(document.title)),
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
    if (!(confirmed ?? false)) return;
    try {
      await ref.read(documentsRepositoryProvider).delete(document);
      _reload(ref);
    } catch (error) {
      if (context.mounted) _show(context, userMessageFor(error));
    }
  }

  void _show(BuildContext context, String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final documents = ref.watch(documentsProvider(flatId));
    final permissions = ref.watch(flatProvider(flatId)).value?.permissions;
    final members = ref.watch(flatMembersProvider(flatId)).value ?? const [];
    final names = {for (final m in members) m.userId: m.displayName};
    final memberColors = GlowColors.of(context).memberColorsFor(members);
    final userId = ref.watch(currentUserProvider)?.id ?? '';

    final screen = Scaffold(
      appBar: AppBar(title: Text(l10n.documentsTitle)),
      floatingActionButton: permissions?.canCreateContent ?? false
          ? GlowButton(
              onPressed: () => context.push('/flats/$flatId/documents/upload'),
              icon: Icons.upload_file,
              label: l10n.documentsUpload,
            )
          : null,
      body: AsyncContent(
        value: documents,
        onRetry: () => _reload(ref),
        builder: (list) => RefreshIndicator(
          onRefresh: () {
            _reload(ref);
            return ref.read(documentsProvider(flatId).future);
          },
          child: list.isEmpty
              ? EmptyState(
                  icon: Icons.folder_open_outlined,
                  message: l10n.documentsEmpty,
                )
              : ListView(
                  padding: centeredPadding(context, top: 8, bottom: 112),
                  children: [
                    for (final (index, document) in list.indexed)
                      Entrance(
                        key: ValueKey(document.id),
                        index: index,
                        // Each document is held by its uploader's magnet.
                        child: AuthorRow(
                          memberColor:
                              memberColors[document.createdBy] ??
                              Theme.of(context).colorScheme.outline,
                          author: names[document.createdBy] ?? '',
                          child: ListTile(
                            contentPadding: const EdgeInsets.only(
                              left: 8,
                              right: 4,
                            ),
                            leading: Icon(
                              document.isImage
                                  ? Icons.image_outlined
                                  : Icons.picture_as_pdf_outlined,
                              semanticLabel: document.isImage
                                  ? l10n.documentsImage
                                  : l10n.documentsPdf,
                            ),
                            title: Text(document.title),
                            subtitle: Text(
                              '${names[document.createdBy] ?? '…'} · '
                              '${formatDate(document.createdAt)} · '
                              '${formatFileSize(document.sizeBytes)}',
                            ),
                            onTap: () => _open(context, ref, document),
                            trailing:
                                permissions?.canEditItem(
                                      createdBy: document.createdBy,
                                      userId: userId,
                                    ) ??
                                    false
                                ? IconButton(
                                    tooltip: l10n.documentsDeleteTooltip(
                                      document.title,
                                    ),
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () =>
                                        _delete(context, ref, document),
                                  )
                                : null,
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
    return ConnectionRecovery(
      provider: documentsProvider(flatId),
      onReload: () => _reload(ref),
      recoveredMessage: l10n.documentsRecovered,
      child: screen,
    );
  }
}
