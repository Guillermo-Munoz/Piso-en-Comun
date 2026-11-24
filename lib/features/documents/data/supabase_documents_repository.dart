import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
      await _putWithProgress(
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

  /// Same multipart PUT as the SDK's uploadBinaryToSignedUrl, sent in
  /// chunks so progress can be reported. On web the browser buffers the
  /// body, so progress there advances in larger steps.
  Future<void> _putWithProgress(
    Uri url,
    Uint8List bytes,
    String mimeType,
    void Function(double) onProgress,
  ) async {
    final multipart = http.MultipartRequest('PUT', url)
      ..headers['x-upsert'] = 'false'
      ..fields['cacheControl'] = '3600'
      ..files.add(
        http.MultipartFile.fromBytes(
          '',
          bytes,
          filename: '',
          contentType: MediaType.parse(mimeType),
        ),
      );
    final total = multipart.contentLength;
    final body = multipart.finalize();

    final request = http.StreamedRequest('PUT', url)
      ..headers.addAll(multipart.headers)
      ..contentLength = total;

    var sent = 0;
    unawaited(
      body
          .expand(_chunks)
          .forEach((chunk) {
            request.sink.add(chunk);
            sent += chunk.length;
            onProgress(total == 0 ? 1 : sent / total);
          })
          .then(
            (_) => request.sink.close(),
            onError: (Object error) {
              request.sink.addError(error);
              request.sink.close();
            },
          ),
    );

    final response = await http.Response.fromStream(await _http.send(request));
    if (response.statusCode >= 300) {
      throw storageErrorFromResponse(response.statusCode, response.body);
    }
  }

  static Iterable<List<int>> _chunks(List<int> data) sync* {
    const size = 64 * 1024;
    for (var start = 0; start < data.length; start += size) {
      yield data.sublist(
        start,
        start + size > data.length ? data.length : start + size,
      );
    }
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

/// Storage reports its own status (for example 413 or 415) inside the JSON
/// body, sometimes with a different HTTP status. Prefer the body's, as the
/// SDK does, so the user gets the right explanation.
StorageException storageErrorFromResponse(int httpStatus, String body) {
  var status = httpStatus.toString();
  var message = body;
  try {
    final json = jsonDecode(body);
    if (json is Map) {
      status = (json['statusCode'] ?? status).toString();
      message = (json['message'] ?? message).toString();
    }
  } on FormatException {
    // Not JSON: keep the HTTP status and the raw body.
  }
  return StorageException(message, statusCode: status);
}
