import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piso_en_comun/features/profile/data/supabase_profile_repository.dart';
import 'package:supabase/supabase.dart';

import '../../../core/fake_photo_picker.dart';

const _base = 'https://project.test';

/// Fake Supabase server: records every request and answers the routes the
/// profile photo methods use.
class _FakeServer {
  _FakeServer({this.previousPhoto, this.rpcError, this.removeFails = false});

  /// What set_profile_photo returns: the photo it replaced.
  String? previousPhoto;

  /// Database error key set_profile_photo raises, if any.
  String? rpcError;
  bool removeFails;

  final calls = <String>[];
  final rpcBodies = <Map<String, dynamic>>[];
  final removedPaths = <List<dynamic>>[];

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
    const json = {'content-type': 'application/json'};
    if (request.method == 'POST' && path.contains('/object/upload/sign/')) {
      return http.Response(
        jsonEncode({
          'url': '/object/upload/sign/profile-photos/paula/photo-2?token=tok',
        }),
        200,
      );
    }
    if (request.method == 'POST' && path.contains('/object/sign/')) {
      return http.Response(
        jsonEncode({
          'signedURL': '/object/sign/profile-photos/paula/photo-1?token=tok',
        }),
        200,
      );
    }
    if (request.method == 'PUT') return http.Response('{"Key":"ok"}', 200);
    if (path.endsWith('/rpc/set_profile_photo')) {
      rpcBodies.add(jsonDecode(request.body) as Map<String, dynamic>);
      if (rpcError case final key?) {
        return http.Response(
          jsonEncode({'code': '22023', 'message': key}),
          400,
          headers: json,
        );
      }
      return http.Response(jsonEncode(previousPhoto), 200, headers: json);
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
    if (request.method == 'GET' && path.endsWith('/rest/v1/profiles')) {
      return http.Response(
        jsonEncode({
          'id': 'paula',
          'display_name': 'Paula',
          'avatar_path': 'paula/photo-1',
        }),
        200,
        headers: json,
      );
    }
    return http.Response('not found', 404);
  }

  SupabaseProfileRepository repository() => SupabaseProfileRepository(
    SupabaseClient(_base, 'sb_publishable_test', httpClient: client),
    httpClient: client,
    newId: () => 'photo-2',
  );
}

void main() {
  test('the profile is read with its photo path', () async {
    final profile = await _FakeServer().repository().fetch('paula');

    expect(profile.avatarPath, 'paula/photo-1');
  });

  test('a new photo is uploaded to a new file in the user folder, set, and '
      'the old file removed', () async {
    final server = _FakeServer(previousPhoto: 'paula/photo-1');
    final progress = <double>[];

    final path = await server.repository().setPhoto(
      'paula',
      testPhoto(),
      onProgress: progress.add,
    );

    expect(path, 'paula/photo-2');
    expect(server.calls, [
      'POST /storage/v1/object/upload/sign/profile-photos/paula/photo-2',
      'PUT /storage/v1/object/upload/sign/profile-photos/paula/photo-2',
      'POST /rest/v1/rpc/set_profile_photo',
      'DELETE /storage/v1/object/profile-photos',
    ]);
    expect(server.rpcBodies.single, {'p_path': 'paula/photo-2'});
    expect(server.removedPaths.single, ['paula/photo-1']);
    expect(progress.last, 1);
  });

  test('the first photo removes nothing', () async {
    final server = _FakeServer();

    await server.repository().setPhoto(
      'paula',
      testPhoto(),
      onProgress: (_) {},
    );

    expect(server.calls.last, 'POST /rest/v1/rpc/set_profile_photo');
    expect(server.removedPaths, isEmpty);
  });

  test('a failed removal of the old file still sets the photo', () async {
    final server = _FakeServer(
      previousPhoto: 'paula/photo-1',
      removeFails: true,
    );

    final path = await server.repository().setPhoto(
      'paula',
      testPhoto(),
      onProgress: (_) {},
    );

    expect(path, 'paula/photo-2');
  });

  test(
    'a refused photo keeps the old file and removes only the new one',
    () async {
      final server = _FakeServer(
        previousPhoto: 'paula/photo-1',
        rpcError: 'invalid_photo_path',
      );

      await expectLater(
        server.repository().setPhoto('paula', testPhoto(), onProgress: (_) {}),
        throwsA(
          isA<PostgrestException>().having(
            (e) => e.message,
            'message',
            'invalid_photo_path',
          ),
        ),
      );
      expect(server.removedPaths.single, ['paula/photo-2']);
    },
  );

  test('removing the photo clears it, then removes its file', () async {
    final server = _FakeServer(previousPhoto: 'paula/photo-1');

    await server.repository().removePhoto();

    expect(server.rpcBodies.single, {'p_path': null});
    expect(server.removedPaths.single, ['paula/photo-1']);
  });

  test('the photo is shown through a signed URL', () async {
    final url = await _FakeServer().repository().photoUrl('paula/photo-1');

    expect(url.path, contains('/object/sign/profile-photos/paula/photo-1'));
  });
}
