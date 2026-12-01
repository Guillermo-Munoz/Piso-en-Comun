import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/storage/signed_upload.dart';
import '../domain/document.dart';
import '../domain/documents_repository.dart';

const documentsBucket = 'flat-documents';

class SupabaseDocumentsRepository implements DocumentsRepository {
  SupabaseDocumentsRepository(this._client, {http.Client? httpClient})
    : _http = httpClient ?? http.Client();

  final SupabaseClient _client;
  final http.Client _http;

  StorageFileApi get _bucket => _client.storage.from(documentsBucket);

  @override
  Future<List<FlatDocument>> fetchDocuments(String flatId) async {
    final rows = await _client
        .from('flat_documents')
        .select(
          'id, flat_id, created_by, title, storage_path, mime_type, '
          'size_bytes, created_at',
        )
        .eq('flat_id', flatId)
        .order('created_at', ascending: false);
    return [
      for (final row in rows)
        FlatDocument(
          id: row['id'] as String,
          flatId: row['flat_id'] as String,
          createdBy: row['created_by'] as String,
          title: row['title'] as String,
          storagePath: row['storage_path'] as String,
          mimeType: row['mime_type'] as String,
          sizeBytes: row['size_bytes'] as int,
          createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
        ),
    ];
  }

  @override
  Future<void> upload(
    DocumentUpload upload, {
    required void Function(double progress) onProgress,
  }) async {
    final path = upload.storagePath;
    // A retry after a failed registration finds the file already there.
    if (!await _bucket.exists(path)) {
      // Creating the signed URL checks the upload policy (member with write
      // rights, active flat); the bucket checks type and size.
      final signed = await _bucket.createSignedUploadUrl(path);
      await putWithProgress(
        _http,
        Uri.parse(signed.signedUrl),
        upload.file.bytes,
        upload.mimeType,
        onProgress,
      );
    }
    onProgress(1);
    await _client.rpc(
      'register_document',
      params: {
        'p_id': upload.id,
        'p_flat_id': upload.flatId,
        'p_title': upload.title.trim(),
      },
    );
  }

  @override
  Future<Uri> downloadUrl(FlatDocument document) async =>
      Uri.parse(await _bucket.createSignedUrl(document.storagePath, 60));

  @override
  Future<void> delete(FlatDocument document) async {
    // The entry goes first, so it disappears even if removing the file
    // fails; an orphan file is invisible to everyone.
    await _client.rpc('delete_document', params: {'p_id': document.id});
    try {
      await _bucket.remove([document.storagePath]);
    } on StorageException {
      // Left in the private bucket, unreachable from the app.
    }
  }
}
