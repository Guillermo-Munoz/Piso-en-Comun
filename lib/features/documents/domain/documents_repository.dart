import 'document.dart';

abstract interface class DocumentsRepository {
  Future<List<FlatDocument>> fetchDocuments(String flatId);

  /// Uploads the file (skipped if it is already in Storage) and then
  /// registers the entry, which only exists once the file does. Safe to
  /// repeat after a failure: it continues where it stopped.
  Future<void> upload(
    DocumentUpload upload, {
    required void Function(double progress) onProgress,
  });

  /// A short-lived signed URL. Storage refuses it to anyone who is not a
  /// member of the flat.
  Future<Uri> downloadUrl(FlatDocument document);

  Future<void> delete(FlatDocument document);
}

abstract interface class DocumentPicker {
  /// Null when the user cancels.
  Future<PickedDocument?> pick();
}

abstract interface class UrlOpener {
  Future<void> open(Uri url);
}
