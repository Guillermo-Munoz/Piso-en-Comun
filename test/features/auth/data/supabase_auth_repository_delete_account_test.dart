import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piso_en_comun/features/auth/data/supabase_auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _base = 'https://project.test';
const _json = {'content-type': 'application/json'};

/// Fake Supabase server for account deletion: one solo flat whose folder in
/// each bucket holds the names in [files] until they are removed.
class _FakeServer {
  _FakeServer({
    required this.files,
    this.removeRefused = false,
    this.profilePhoto,
    this.profilePhotoFails = false,
  });

  /// Bucket id → file names in the solo flat's folder.
  final Map<String, List<String>> files;
  final bool removeRefused;

  /// What set_profile_photo returns: the photo it cleared.
  final String? profilePhoto;

  /// set_profile_photo answers with a server error.
  final bool profilePhotoFails;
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
    final list = RegExp(r'/object/list/([^/]+)$').firstMatch(path);
    if (list != null) {
      return http.Response(
        jsonEncode([
          for (final name in files[list[1]] ?? const <String>[]) {'name': name},
        ]),
        200,
        headers: _json,
      );
    }
    final remove = RegExp(r'/storage/v1/object/([^/]+)$').firstMatch(path);
    if (request.method == 'DELETE' && remove != null) {
      if (removeRefused) return http.Response('[]', 200, headers: _json);
      final prefixes = (jsonDecode(request.body)['prefixes'] as List)
          .cast<String>();
      removedPaths.addAll(prefixes.map((p) => '${remove[1]}/$p'));
      files[remove[1]]?.clear();
      return http.Response(
        jsonEncode([
          for (final p in prefixes) {'name': p},
        ]),
        200,
        headers: _json,
      );
    }
    if (path.endsWith('/rpc/set_profile_photo')) {
      if (profilePhotoFails) {
        return http.Response(
          '{"code":"XX000","message":"boom"}',
          500,
          headers: _json,
        );
      }
      return http.Response(jsonEncode(profilePhoto), 200, headers: _json);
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
  test('empties the folders of solo flats in every bucket, then deletes the '
      'account', () async {
    final server = _FakeServer(
      files: {
        'flat-documents': ['doc-1', 'doc-2'],
        'flat-covers': ['cover-1'],
        'flat-issue-photos': ['issue-1'],
      },
    );

    await server.repository().deleteAccount();

    expect(server.removedPaths, [
      'flat-documents/flat-1/doc-1',
      'flat-documents/flat-1/doc-2',
      'flat-covers/flat-1/cover-1',
      'flat-issue-photos/flat-1/issue-1',
    ]);
    final calls = server.calls.where((c) => !c.contains('/auth/')).toList();
    expect(calls.first, 'POST /rest/v1/rpc/account_deletion_solo_flats');
    expect(calls.last, 'POST /rest/v1/rpc/delete_my_account');
  });

  test('clears the profile photo and removes its file before deleting the '
      'account', () async {
    final server = _FakeServer(files: {}, profilePhoto: 'paula/photo-1');

    await server.repository().deleteAccount();

    expect(server.removedPaths, ['profile-photos/paula/photo-1']);
    final calls = server.calls.where((c) => !c.contains('/auth/')).toList();
    expect(calls.sublist(calls.length - 3), [
      'POST /rest/v1/rpc/set_profile_photo',
      'DELETE /storage/v1/object/profile-photos',
      'POST /rest/v1/rpc/delete_my_account',
    ]);
  });

  test('a failed photo cleanup does not stop the deletion', () async {
    final server = _FakeServer(files: {}, profilePhotoFails: true);

    await server.repository().deleteAccount();

    expect(server.calls, contains('POST /rest/v1/rpc/delete_my_account'));
    expect(server.removedPaths, isEmpty);
  });

  test('an empty folder is listed once and not removed', () async {
    final server = _FakeServer(
      files: {
        'flat-documents': ['doc-1'],
      },
    );

    await server.repository().deleteAccount();

    expect(
      server.calls.where((c) => c.startsWith('DELETE /storage')).toList(),
      ['DELETE /storage/v1/object/flat-documents'],
    );
  });

  test('a refused file delete stops before deleting the account', () async {
    final server = _FakeServer(
      files: {
        'flat-documents': ['doc-1'],
      },
      removeRefused: true,
    );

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
