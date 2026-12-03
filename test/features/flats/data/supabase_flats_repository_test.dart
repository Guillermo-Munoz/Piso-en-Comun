import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piso_en_comun/features/flats/data/supabase_flats_repository.dart';
import 'package:supabase/supabase.dart';

import '../../../core/fake_photo_picker.dart';

const _base = 'https://project.test';

/// Fake Supabase server: records every request and answers the routes the
/// flat cover methods use.
class _FakeServer {
  _FakeServer({this.previousCover, this.removeFails = false, this.rpcError});

  /// What set_flat_cover returns: the cover it replaced.
  String? previousCover;
  bool removeFails;

  /// Database error key set_flat_cover raises, if any.
  String? rpcError;

  final calls = <String>[];
  final rpcBodies = <Map<String, dynamic>>[];
  final removedPaths = <List<dynamic>>[];
  Map<String, dynamic>? signBody;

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
    const json = {'content-type': 'application/json'};
    if (request.method == 'POST' && path.contains('/object/upload/sign/')) {
      return http.Response(
        jsonEncode({
          'url': '/object/upload/sign/flat-covers/flat-1/cover-2?token=tok',
        }),
        200,
      );
    }
    if (request.method == 'POST' && path.contains('/object/sign/')) {
      signBody = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'signedURL': '/object/sign/flat-covers/flat-1/cover-1?token=tok',
        }),
        200,
      );
    }
    if (request.method == 'PUT') {
      return http.Response('{"Key":"ok"}', 200);
    }
    if (path.endsWith('/rpc/set_flat_cover')) {
      rpcBodies.add(jsonDecode(request.body) as Map<String, dynamic>);
      if (rpcError case final key?) {
        return http.Response(
          jsonEncode({'code': 'P0001', 'message': key}),
          400,
          headers: json,
        );
      }
      return http.Response(jsonEncode(previousCover), 200, headers: json);
    }
    if (request.method == 'DELETE' && path.contains('/storage/v1/object/')) {
      removedPaths.add(
        (jsonDecode(request.body) as Map<String, dynamic>)['prefixes']
            as List<dynamic>,
      );
      return removeFails
          ? http.Response('{"statusCode":"500","message":"boom"}', 500)
          : http.Response('[]', 200);
    }
    if (request.method == 'GET' &&
        path.endsWith('/rest/v1/flat_members') &&
        request.url.queryParameters['select']!.contains('avatar_path')) {
      return http.Response(
        jsonEncode([
          {
            'user_id': 'paula',
            'role': 'owner',
            'joined_at': '2026-09-01T10:00:00Z',
            'profiles': {
              'display_name': 'Paula',
              'deleted_at': null,
              'avatar_path': 'paula/photo-1',
            },
          },
        ]),
        200,
        headers: json,
      );
    }
    if (request.method == 'GET' && path.endsWith('/rest/v1/flat_members')) {
      return http.Response(
        jsonEncode([
          {
            'role': 'owner',
            'flats': {
              'id': 'flat-1',
              'title': 'Piso Lavapiés',
              'address': 'Calle Mayor 1',
              'start_date': '2026-09-01',
              'end_date': '2027-06-30',
              'description': null,
              'archived_at': null,
              'cover_path': 'flat-1/cover-1',
            },
          },
        ]),
        200,
        headers: json,
      );
    }
    return http.Response('not found', 404);
  }

  SupabaseFlatsRepository repository() => SupabaseFlatsRepository(
    SupabaseClient(_base, 'sb_publishable_test', httpClient: client),
    httpClient: client,
    newId: () => 'cover-2',
  );
}

void main() {
  test('flats are read with their cover path', () async {
    final server = _FakeServer();

    final flats = await server.repository().fetchMyFlats('paula');

    expect(flats.single.flat.coverPath, 'flat-1/cover-1');
  });

  test('members are read with their profile photo path', () async {
    final members = await _FakeServer().repository().fetchMembers('flat-1');

    expect(members.single.avatarPath, 'paula/photo-1');
  });

  test(
    'a new cover is uploaded to a new file, set, and the old file removed',
    () async {
      final server = _FakeServer(previousCover: 'flat-1/cover-1');
      final progress = <double>[];

      final path = await server.repository().setCover(
        'flat-1',
        testPhoto(size: 200 * 1024),
        onProgress: progress.add,
      );

      expect(path, 'flat-1/cover-2');
      expect(server.calls, [
        'POST /storage/v1/object/upload/sign/flat-covers/flat-1/cover-2',
        'PUT /storage/v1/object/upload/sign/flat-covers/flat-1/cover-2',
        'POST /rest/v1/rpc/set_flat_cover',
        'DELETE /storage/v1/object/flat-covers',
      ]);
      expect(server.rpcBodies.single, {
        'p_flat_id': 'flat-1',
        'p_path': 'flat-1/cover-2',
      });
      expect(server.removedPaths.single, ['flat-1/cover-1']);
      expect(progress.last, 1);
    },
  );

  test('the first cover removes nothing', () async {
    final server = _FakeServer();

    await server.repository().setCover(
      'flat-1',
      testPhoto(),
      onProgress: (_) {},
    );

    expect(server.calls.last, 'POST /rest/v1/rpc/set_flat_cover');
  });

  test('a failed removal of the old file still sets the cover', () async {
    final server = _FakeServer(
      previousCover: 'flat-1/cover-1',
      removeFails: true,
    );

    final path = await server.repository().setCover(
      'flat-1',
      testPhoto(),
      onProgress: (_) {},
    );

    expect(path, 'flat-1/cover-2');
  });

  test('a refused cover is reported and its uploaded file removed', () async {
    final server = _FakeServer(rpcError: 'flat_archived');

    await expectLater(
      server.repository().setCover('flat-1', testPhoto(), onProgress: (_) {}),
      throwsA(
        isA<PostgrestException>().having(
          (e) => e.message,
          'message',
          'flat_archived',
        ),
      ),
    );
    expect(server.removedPaths.single, ['flat-1/cover-2']);
  });

  test('removing the cover clears it, then removes its file', () async {
    final server = _FakeServer(previousCover: 'flat-1/cover-1');

    await server.repository().removeCover('flat-1');

    expect(server.calls, [
      'POST /rest/v1/rpc/set_flat_cover',
      'DELETE /storage/v1/object/flat-covers',
    ]);
    expect(server.rpcBodies.single, {'p_flat_id': 'flat-1', 'p_path': null});
    expect(server.removedPaths.single, ['flat-1/cover-1']);
  });

  test('the cover URL is signed for one hour', () async {
    final server = _FakeServer();

    final url = await server.repository().coverUrl('flat-1/cover-1');

    expect(
      server.calls.single,
      'POST /storage/v1/object/sign/flat-covers/flat-1/cover-1',
    );
    expect(server.signBody, {'expiresIn': 3600});
    expect(url.path, contains('/object/sign/flat-covers/flat-1/cover-1'));
  });
}
