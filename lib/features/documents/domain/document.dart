/// Private flat documents: rules about which files are accepted and how
/// they are named and shown. Pure Dart.
library;

import 'dart:typed_data';

/// Same limit as the Storage bucket: 10 MB.
const maxDocumentBytes = 10 * 1024 * 1024;

const _mimeByExtension = {
  'pdf': 'application/pdf',
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'png': 'image/png',
};

const allowedDocumentExtensions = ['pdf', 'jpg', 'jpeg', 'png'];

class FlatDocument {
  const FlatDocument({
    required this.id,
    required this.flatId,
    required this.createdBy,
    required this.title,
    required this.storagePath,
    required this.mimeType,
    required this.sizeBytes,
    required this.createdAt,
  });

  final String id;
  final String flatId;
  final String createdBy;
  final String title;
  final String storagePath;
  final String mimeType;
  final int sizeBytes;
  final DateTime createdAt;

  bool get isImage => mimeType.startsWith('image/');
}

/// A file chosen by the user, before upload.
class PickedDocument {
  const PickedDocument({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;

  int get size => bytes.length;
}

/// Everything needed to upload and register one document. [id] is
/// generated once, so a retry targets the same file and entry.
class DocumentUpload {
  const DocumentUpload({
    required this.id,
    required this.flatId,
    required this.title,
    required this.file,
    required this.mimeType,
  });

  final String id;
  final String flatId;
  final String title;
  final PickedDocument file;
  final String mimeType;

  String get storagePath => documentStoragePath(flatId, id);
}

enum DocumentFileProblem { unsupportedType, tooLarge, empty }

String? documentMimeType(String fileName) {
  final dot = fileName.lastIndexOf('.');
  if (dot < 0) return null;
  return _mimeByExtension[fileName.substring(dot + 1).toLowerCase()];
}

DocumentFileProblem? checkDocumentFile(String fileName, int sizeBytes) {
  if (documentMimeType(fileName) == null) {
    return DocumentFileProblem.unsupportedType;
  }
  if (sizeBytes <= 0) return DocumentFileProblem.empty;
  if (sizeBytes > maxDocumentBytes) return DocumentFileProblem.tooLarge;
  return null;
}

String documentStoragePath(String flatId, String documentId) =>
    '$flatId/$documentId';

/// Same unit as the database check (char_length counts code points, which
/// Dart exposes as runes), so a valid title here is valid there.
const maxDocumentTitleLength = 100;

String suggestedDocumentTitle(String fileName) {
  final dot = fileName.lastIndexOf('.');
  final base = dot > 0 ? fileName.substring(0, dot) : fileName;
  final runes = base.runes;
  return runes.length > maxDocumentTitleLength
      ? String.fromCharCodes(runes.take(maxDocumentTitleLength))
      : base;
}

String? validateDocumentTitle(String? value) {
  final title = (value ?? '').trim();
  if (title.isEmpty) return 'Introduce un título.';
  if (title.runes.length > maxDocumentTitleLength) {
    return 'El título no puede superar los $maxDocumentTitleLength caracteres.';
  }
  return null;
}

/// "900 B", "50,8 KB", "3,0 MB".
String formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024;
  if (kb < 1024) return '${kb.toStringAsFixed(1).replaceAll('.', ',')} KB';
  final mb = kb / 1024;
  return '${mb.toStringAsFixed(1).replaceAll('.', ',')} MB';
}
