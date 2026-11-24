import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/error_view.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/submit_button.dart';
import '../domain/document.dart';
import 'documents_providers.dart';

class UploadDocumentScreen extends ConsumerStatefulWidget {
  const UploadDocumentScreen({super.key, required this.flatId});

  final String flatId;

  @override
  ConsumerState<UploadDocumentScreen> createState() =>
      _UploadDocumentScreenState();
}

class _UploadDocumentScreenState extends ConsumerState<UploadDocumentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  PickedDocument? _file;
  DocumentFileProblem? _problem;

  /// Generated per picked file and kept across retries, so a retry
  /// continues the same upload instead of creating a second document.
  String? _documentId;
  double? _progress;
  String? _error;

  bool get _uploading => _progress != null && _error == null;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final file = await ref.read(documentPickerProvider).pick();
    if (file == null || !mounted) return;
    setState(() {
      _file = file;
      _problem = checkDocumentFile(file.name, file.size);
      _documentId = const Uuid().v4();
      _progress = null;
      _error = null;
      _title.text = suggestedDocumentTitle(file.name);
    });
  }

  Future<void> _upload() async {
    final file = _file;
    if (file == null || _problem != null || _uploading) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _progress = 0;
      _error = null;
    });
    try {
      await ref
          .read(documentsRepositoryProvider)
          .upload(
            DocumentUpload(
              id: _documentId!,
              flatId: widget.flatId,
              title: _title.text,
              file: file,
              mimeType: documentMimeType(file.name)!,
            ),
            onProgress: (value) {
              if (mounted) setState(() => _progress = value);
            },
          );
      if (!mounted) return;
      ref.invalidate(documentsProvider(widget.flatId));
      final messenger = ScaffoldMessenger.of(context);
      context.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Documento subido.')),
      );
    } catch (error) {
      if (mounted) setState(() => _error = userMessageFor(error));
    }
  }

  String _problemMessage(DocumentFileProblem problem) => switch (problem) {
    DocumentFileProblem.unsupportedType =>
      'Solo se admiten archivos PDF, JPEG o PNG.',
    DocumentFileProblem.tooLarge => 'El archivo supera los 10 MB.',
    DocumentFileProblem.empty => 'El archivo está vacío.',
  };

  @override
  Widget build(BuildContext context) {
    final file = _file;
    return Form(
      key: _formKey,
      child: FormPage(
        title: 'Subir documento',
        children: [
          const Text(
            'Contratos, recibos, inventarios o fotos: PDF, JPEG o '
            'PNG de hasta 10 MB. Solo los miembros del piso podrán abrirlo.',
          ),
          OutlinedButton.icon(
            onPressed: _uploading ? null : _pick,
            icon: const Icon(Icons.attach_file),
            label: Text(
              file == null ? 'Elegir archivo' : 'Elegir otro archivo',
            ),
          ),
          if (file != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.insert_drive_file_outlined),
              title: Text(file.name),
              subtitle: Text(formatFileSize(file.size)),
            ),
          if (_problem case final problem?)
            FormErrorText(_problemMessage(problem)),
          if (file != null && _problem == null)
            TextFormField(
              controller: _title,
              enabled: !_uploading,
              decoration: const InputDecoration(labelText: 'Título visible'),
              validator: validateDocumentTitle,
            ),
          if (_progress case final progress? when _error == null) ...[
            LinearProgressIndicator(value: progress),
            Text(
              progress >= 1
                  ? 'Guardando…'
                  : 'Subiendo… ${(progress * 100).round()} %',
            ),
          ],
          if (_error case final error?) ...[
            FormErrorText(error),
            OutlinedButton.icon(
              onPressed: _upload,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
          SubmitButton(
            label: 'Subir',
            submitting: _uploading,
            onPressed: file != null && _problem == null && _error == null
                ? _upload
                : null,
          ),
        ],
      ),
    );
  }
}
