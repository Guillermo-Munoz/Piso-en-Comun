import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Uploads [bytes] to a Storage signed upload [url] (from
/// `createSignedUploadUrl`), reporting progress from 0 to 1.
///
/// Same multipart PUT as the SDK's uploadBinaryToSignedUrl, sent in chunks
/// so progress can be reported. On web the browser buffers the body, so
/// progress there advances in larger steps. Throws a [StorageException]
/// when Storage refuses the file.
Future<void> putWithProgress(
  http.Client client,
  Uri url,
  Uint8List bytes,
  String mimeType,
  void Function(double progress) onProgress,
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

  final response = await http.Response.fromStream(await client.send(request));
  if (response.statusCode >= 300) {
    throw storageErrorFromResponse(response.statusCode, response.body);
  }
}

Iterable<List<int>> _chunks(List<int> data) sync* {
  const size = 64 * 1024;
  for (var start = 0; start < data.length; start += size) {
    yield data.sublist(
      start,
      start + size > data.length ? data.length : start + size,
    );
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
