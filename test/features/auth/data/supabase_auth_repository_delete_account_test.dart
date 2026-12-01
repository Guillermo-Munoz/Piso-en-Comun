import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piso_en_comun/features/auth/data/supabase_auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _base = 'https://project.test';
const _json = {'content-type': 'application/json'};

/// Fake Supabase server for account deletion: one solo flat whose folder
/// holds [files] until they are removed.
class _FakeServer {
  _FakeServer({required this.files, this.removeRefused = false});

  final List<String> files;
  final bool removeRefused;
  final calls = <String>[];
  final removedPaths = <String>[];

  late final client = MockClient((request) async {
    final response = _route(request);
    // PostgREST reads the request back from the response.
    return http.Response.bytes(
      response.bodyBytes,
      response.statusCode,
      headers: response.headers,
      request: request,
    );
  });

  http.Response _route(http.Request request) {
    final path = request.url.path;
    calls.add('${request.method} $path');
    if (path.endsWith('/rpc/account_deletion_solo_flats')) {
      return http.Response('["flat-1"]', 200, headers: _json);
    }
    if (path.endsWith('/object/list/flat-documents')) {
      return http.Response(
        jsonEncode([
          for (final name in files) {'name': name},
        ]),
        200,
        headers: _json,
      );
    }
    if (request.method == 'DELETE' && path.endsWith('/object/flat-documents')) {
      if (removeRefused) return http.Response('[]', 200, headers: _json);
      final prefixes = (jsonDecode(request.body)['prefixes'] as List)
          .cast<String>();
      removedPaths.addAll(prefixes);
      files.clear();
      return http.Response(
        jsonEncode([
          for (final p in prefixes) {'name': p},
        ]),
        200,
        headers: _json,
      );
    }
    if (path.endsWith('/rpc/delete_my_account')) {
      return http.Response('', 204);
    }
    return http.Response('not found', 404);
  }

  SupabaseAuthRepository repository() => SupabaseAuthRepository(
    SupabaseClient(
      _base,
      'sb_publishable_test',
      httpClient: client,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    ),
  );
}

void main() {
  test('empties the folders of solo flats, then deletes the account', () async {
    final server = _FakeServer(files: ['doc-1', 'doc-2']);

    await server.repository().deleteAccount();

    expect(server.removedPaths, ['flat-1/doc-1', 'flat-1/doc-2']);
    expect(server.calls.where((c) => !c.contains('/auth/')).toList(), [
      'POST /rest/v1/rpc/account_deletion_solo_flats',
      'POST /storage/v1/object/list/flat-documents',
      'DELETE /storage/v1/object/flat-documents',
      'POST /storage/v1/object/list/flat-documents',
      'POST /rest/v1/rpc/delete_my_account',
    ]);
  });

  test('a refused file delete stops before deleting the account', () async {
    final server = _FakeServer(files: ['doc-1'], removeRefused: true);

    await expectLater(
      server.repository().deleteAccount(),
      throwsA(isA<StorageException>()),
    );

    expect(
      server.calls,
      isNot(contains('POST /rest/v1/rpc/delete_my_account')),
    );
  });
}
