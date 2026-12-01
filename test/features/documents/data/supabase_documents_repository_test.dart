import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piso_en_comun/core/storage/signed_upload.dart';
import 'package:piso_en_comun/features/documents/data/supabase_documents_repository.dart';
import 'package:piso_en_comun/features/documents/domain/document.dart';
import 'package:supabase/supabase.dart';

const _base = 'https://project.test';

/// Fake Supabase server: records every request and answers the routes the
/// documents repository uses.
class _FakeServer {
  _FakeServer({
    this.fileExists = false,
    this.putResponse,
    this.removeFails = false,
  });

  bool fileExists;
  http.Response? putResponse;
  bool removeFails;
  final calls = <String>[];
  Uint8List? uploadedBody;

  late final client = MockClient((request) async {
    final response = await _route(request);
    // PostgREST reads the request back from the response.
    return http.Response.bytes(
      response.bodyBytes,
      response.statusCode,
      headers: response.headers,
      request: request,
    );
  });

  Future<http.Response> _route(http.Request request) async {
    final path = request.url.path;
    calls.add('${request.method} $path');
    if (request.method == 'HEAD') {
      return http.Response('', fileExists ? 200 : 404);
    }
    if (request.method == 'POST' && path.contains('/object/upload/sign/')) {
      return http.Response(
        jsonEncode({
          'url': '/object/upload/sign/flat-documents/flat-1/doc-1?token=tok',
        }),
        200,
      );
    }
    if (request.method == 'PUT') {
      uploadedBody = request.bodyBytes;
      return putResponse ?? http.Response('{"Key":"ok"}', 200);
    }
    if (path.endsWith('/rpc/register_document') ||
        path.endsWith('/rpc/delete_document')) {
      return http.Response(
        '{}',
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    if (request.method == 'DELETE' && path.contains('/storage/v1/object/')) {
      return removeFails
          ? http.Response('{"statusCode":"500","message":"boom"}', 500)
          : http.Response('[]', 200);
    }
    return http.Response('not found', 404);
  }

  SupabaseDocumentsRepository repository() => SupabaseDocumentsRepository(
    SupabaseClient(_base, 'sb_publishable_test', httpClient: client),
    httpClient: client,
  );
}

DocumentUpload _upload({int size = 200 * 1024}) => DocumentUpload(
  id: 'doc-1',
  flatId: 'flat-1',
  title: 'Contrato',
  file: PickedDocument(name: 'contrato.pdf', bytes: Uint8List(size)),
  mimeType: 'application/pdf',
);

final _document = FlatDocument(
  id: 'doc-1',
  flatId: 'flat-1',
  createdBy: 'paula',
  title: 'Contrato',
  storagePath: 'flat-1/doc-1',
  mimeType: 'application/pdf',
  sizeBytes: 200,
  createdAt: DateTime(2026, 9, 1),
);

void main() {
  test(
    'a new file is uploaded with growing progress, then registered',
    () async {
      final server = _FakeServer();
      final progress = <double>[];

      await server.repository().upload(_upload(), onProgress: progress.add);

      expect(server.calls, [
        'HEAD /storage/v1/object/flat-documents/flat-1/doc-1',
        'POST /storage/v1/object/upload/sign/flat-documents/flat-1/doc-1',
        'PUT /storage/v1/object/upload/sign/flat-documents/flat-1/doc-1',
        'POST /rest/v1/rpc/register_document',
      ]);
      expect(progress.length, greaterThan(2));
      expect(progress, orderedEquals([...progress]..sort()));
      expect(progress.last, 1);
      expect(server.uploadedBody!.length, greaterThan(200 * 1024));
    },
  );

  test('a retry after the file was stored only registers it', () async {
    final server = _FakeServer(fileExists: true);

    await server.repository().upload(_upload(), onProgress: (_) {});

    expect(server.calls, [
      'HEAD /storage/v1/object/flat-documents/flat-1/doc-1',
      'POST /rest/v1/rpc/register_document',
    ]);
  });

  test('the Storage status inside the error body is the one reported', () async {
    final server = _FakeServer(
      putResponse: http.Response(
        '{"statusCode":"413","error":"Payload too large","message":"too big"}',
        400,
      ),
    );

    await expectLater(
      server.repository().upload(_upload(), onProgress: (_) {}),
      throwsA(
        isA<StorageException>().having(
          (e) => e.statusCode,
          'statusCode',
          '413',
        ),
      ),
    );
    expect(
      server.calls,
      isNot(contains('POST /rest/v1/rpc/register_document')),
    );
  });

  test(
    'deleting removes the entry first and tolerates a failed file removal',
    () async {
      final server = _FakeServer(removeFails: true);

      await server.repository().delete(_document);

      expect(server.calls, [
        'POST /rest/v1/rpc/delete_document',
        'DELETE /storage/v1/object/flat-documents',
      ]);
    },
  );

  test('a non-JSON error keeps the HTTP status', () {
    final error = storageErrorFromResponse(502, 'Bad gateway');
    expect(error.statusCode, '502');
    expect(error.message, 'Bad gateway');
  });
}
