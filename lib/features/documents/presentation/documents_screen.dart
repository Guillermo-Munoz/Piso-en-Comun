import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/error_view.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/widgets/async_content.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../flats/presentation/flats_providers.dart';
import '../domain/document.dart';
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar el documento?'),
        content: Text('«${document.title}» dejará de estar disponible.'),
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
    final documents = ref.watch(documentsProvider(flatId));
    final permissions = ref.watch(flatProvider(flatId)).value?.permissions;
    final members = ref.watch(flatMembersProvider(flatId)).value ?? const [];
    final names = {for (final m in members) m.userId: m.displayName};
    final userId = ref.watch(currentUserProvider)?.id ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Documentos')),
      floatingActionButton: permissions?.canCreateContent ?? false
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/flats/$flatId/documents/upload'),
              icon: const Icon(Icons.upload_file),
              label: const Text('Subir documento'),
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
              ? ListView(
                  padding: const EdgeInsets.all(32),
                  children: const [
                    Icon(Icons.folder_open_outlined, size: 56),
                    SizedBox(height: 16),
                    Text(
                      'Todavía no hay documentos.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: 96),
                  children: [
                    for (final document in list)
                      ListTile(
                        leading: Icon(
                          document.isImage
                              ? Icons.image_outlined
                              : Icons.picture_as_pdf_outlined,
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
                                tooltip: 'Eliminar ${document.title}',
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () =>
                                    _delete(context, ref, document),
                              )
                            : null,
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}
