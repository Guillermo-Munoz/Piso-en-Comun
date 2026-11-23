import 'dart:async';
import 'dart:typed_data';

import 'package:piso_en_comun/features/documents/domain/document.dart';
import 'package:piso_en_comun/features/documents/domain/documents_repository.dart';

class FakeDocumentsRepository implements DocumentsRepository {
  FakeDocumentsRepository([List<FlatDocument>? documents])
    : documents = documents ?? [];

  List<FlatDocument> documents;
  final uploadedIds = <String>[];
  final deleted = <String>[];
  final opened = <String>[];

  /// Errors thrown by the next uploads, in order.
  final uploadErrors = <Object>[];
  Object? downloadError;

  /// Progress values reported by each upload.
  List<double> progressSteps = const [0.25, 0.5, 1];

  @override
  Future<List<FlatDocument>> fetchDocuments(String flatId) async =>
      List.of(documents);

  @override
  Future<void> upload(
    DocumentUpload upload, {
    required void Function(double progress) onProgress,
  }) async {
    uploadedIds.add(upload.id);
    for (final step in progressSteps) {
      onProgress(step);
      await Future<void>.delayed(Duration.zero);
    }
    if (uploadErrors.isNotEmpty) throw uploadErrors.removeAt(0);
  }

  @override
  Future<Uri> downloadUrl(FlatDocument document) async {
    if (downloadError case final error?) throw error;
    opened.add(document.id);
    return Uri.parse('https://example.test/signed/${document.id}');
  }

  @override
  Future<void> delete(FlatDocument document) async => deleted.add(document.id);
}

class FakeDocumentPicker implements DocumentPicker {
  FakeDocumentPicker(this.file);

  PickedDocument? file;

  @override
  Future<PickedDocument?> pick() async => file;
}

PickedDocument pickedFile(String name, int size) =>
    PickedDocument(name: name, bytes: Uint8List(size));

class FakeUrlOpener implements UrlOpener {
  final opened = <Uri>[];

  @override
  Future<void> open(Uri url) async => opened.add(url);
}
