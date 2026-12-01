import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piso_en_comun/core/photos/photo_picker.dart';
import 'package:piso_en_comun/features/issues/data/supabase_issues_repository.dart';
import 'package:piso_en_comun/features/issues/domain/issue.dart';
import 'package:supabase/supabase.dart';

import '../fakes.dart';

const _base = 'https://project.test';

/// Fake Supabase server: records every request and answers the routes the
/// issues repository uses.
class _FakeServer {
  _FakeServer({
    this.photoExists = false,
    this.deletedPhotoPath,
    this.removeFails = false,
  });

  bool photoExists;
  String? deletedPhotoPath;
  bool removeFails;
  final calls = <String>[];
  final bodies = <String, Object?>{};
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

  static const _json = {'content-type': 'application/json'};

  Future<http.Response> _route(http.Request request) async {
    final path = request.url.path;
    calls.add('${request.method} $path');
    if (request.method == 'HEAD') {
      return http.Response('', photoExists ? 200 : 404);
    }
    if (request.method == 'POST' && path.contains('/object/upload/sign/')) {
      return http.Response(
        jsonEncode({
          'url': '/object/upload/sign/flat-issue-photos/flat-1/i1?token=tok',
        }),
        200,
      );
    }
    if (request.method == 'POST' && path.contains('/object/sign/')) {
      bodies[path] = jsonDecode(request.body);
      return http.Response(
        jsonEncode({
          'signedURL': '/object/sign/flat-issue-photos/flat-1/i1?token=t',
        }),
        200,
        headers: _json,
      );
    }
    if (request.method == 'PUT') {
      uploadedBody = request.bodyBytes;
      return http.Response('{"Key":"ok"}', 200);
    }
    if (request.method == 'GET' && path.endsWith('/rest/v1/flat_issues')) {
      return http.Response(
        jsonEncode([
          {
            'id': 'i-fixed',
            'flat_id': 'flat-1',
            'created_by': 'paula',
            'title': 'Persiana',
            'description': null,
            'photo_path': null,
            'status': 'fixed',
            'fixed_at': '2026-10-03T10:00:00+00:00',
            'fixed_by': 'ana',
            'created_at': '2026-10-02T10:00:00+00:00',
          },
          {
            'id': 'i-pending',
            'flat_id': 'flat-1',
            'created_by': 'ana',
            'title': 'Grifo roto',
            'description': 'Gotea sin parar',
            'photo_path': 'flat-1/i-pending',
            'status': 'pending',
            'fixed_at': null,
            'fixed_by': null,
            'created_at': '2026-10-01T10:00:00+00:00',
          },
        ]),
        200,
        headers: _json,
      );
    }
    if (path.contains('/rest/v1/rpc/')) {
      bodies[path] = jsonDecode(request.body);
      final body = path.endsWith('/rpc/delete_issue')
          ? jsonEncode(deletedPhotoPath)
          : '{}';
      return http.Response(body, 200, headers: _json);
    }
    if (request.method == 'DELETE' && path.contains('/storage/v1/object/')) {
      return removeFails
          ? http.Response('{"statusCode":"500","message":"boom"}', 500)
          : http.Response('[]', 200);
    }
    return http.Response('not found', 404);
  }

  SupabaseIssuesRepository repository() => SupabaseIssuesRepository(
    SupabaseClient(_base, 'sb_publishable_test', httpClient: client),
    httpClient: client,
  );
}

const _draft = IssueDraft(
  id: 'i1',
  flatId: 'flat-1',
  title: '  Grifo roto  ',
  description: 'Gotea',
);

final _photo = PickedPhoto(
  bytes: Uint8List(100 * 1024),
  mimeType: 'image/jpeg',
);

void main() {
  test('reads breakdowns pending first, with their photo and status', () async {
    final issues = await _FakeServer().repository().fetchIssues('flat-1');

    expect(issues.map((i) => i.id), ['i-pending', 'i-fixed']);
    final pending = issues.first;
    expect(pending.status, IssueStatus.pending);
    expect(pending.photoPath, 'flat-1/i-pending');
    expect(pending.description, 'Gotea sin parar');
    final fixed = issues.last;
    expect(fixed.status, IssueStatus.fixed);
    expect(fixed.fixedBy, 'ana');
    expect(fixed.fixedAt, DateTime.utc(2026, 10, 3, 10).toLocal());
  });

  test(
    'a report with a photo uploads it first, then creates the breakdown',
    () async {
      final server = _FakeServer();
      final progress = <double>[];

      await server.repository().report(
        _draft,
        photo: _photo,
        onProgress: progress.add,
      );

      expect(server.calls, [
        'HEAD /storage/v1/object/flat-issue-photos/flat-1/i1',
        'POST /storage/v1/object/upload/sign/flat-issue-photos/flat-1/i1',
        'PUT /storage/v1/object/upload/sign/flat-issue-photos/flat-1/i1',
        'POST /rest/v1/rpc/report_issue',
      ]);
      expect(server.uploadedBody!.length, greaterThan(100 * 1024));
      expect(progress.last, 1);
      expect(server.bodies['/rest/v1/rpc/report_issue'], {
        'p_id': 'i1',
        'p_flat_id': 'flat-1',
        'p_title': 'Grifo roto',
        'p_description': 'Gotea',
        'p_has_photo': true,
      });
    },
  );

  test('a report without a photo only creates the breakdown', () async {
    final server = _FakeServer();

    await server.repository().report(
      const IssueDraft(
        id: 'i1',
        flatId: 'flat-1',
        title: 'Grifo roto',
        description: '  ',
      ),
      onProgress: (_) {},
    );

    expect(server.calls, ['POST /rest/v1/rpc/report_issue']);
    expect(server.bodies['/rest/v1/rpc/report_issue'], {
      'p_id': 'i1',
      'p_flat_id': 'flat-1',
      'p_title': 'Grifo roto',
      'p_description': null,
      'p_has_photo': false,
    });
  });

  test('a retry after the photo was stored skips the upload', () async {
    final server = _FakeServer(photoExists: true);

    await server.repository().report(_draft, photo: _photo, onProgress: (_) {});

    expect(server.calls, [
      'HEAD /storage/v1/object/flat-issue-photos/flat-1/i1',
      'POST /rest/v1/rpc/report_issue',
    ]);
  });

  test('marking as fixed and back sends the new status', () async {
    final server = _FakeServer();
    final repository = server.repository();

    await repository.setFixed(testIssue(), true);
    expect(server.bodies['/rest/v1/rpc/set_issue_status'], {
      'p_id': 'i1',
      'p_fixed': true,
    });
    await repository.setFixed(testIssue(), false);
    expect(server.bodies['/rest/v1/rpc/set_issue_status'], {
      'p_id': 'i1',
      'p_fixed': false,
    });
  });

  test('deleting removes the breakdown, then its photo, tolerating a failed removal', () async {
    final server = _FakeServer(
      deletedPhotoPath: 'flat-1/i1',
      removeFails: true,
    );

    await server.repository().delete(testIssue(photoPath: 'flat-1/i1'));

    expect(server.calls, [
      'POST /rest/v1/rpc/delete_issue',
      'DELETE /storage/v1/object/flat-issue-photos',
    ]);
  });

  test('deleting a breakdown without a photo touches no file', () async {
    final server = _FakeServer();

    await server.repository().delete(testIssue());

    expect(server.calls, ['POST /rest/v1/rpc/delete_issue']);
  });

  test('a photo URL is signed for one hour', () async {
    final server = _FakeServer();

    final url = await server.repository().photoUrl('flat-1/i1');

    expect(url.path, contains('/object/sign/flat-issue-photos/flat-1/i1'));
    expect(
      server.bodies['/storage/v1/object/sign/flat-issue-photos/flat-1/i1'],
      {'expiresIn': 3600},
    );
  });
}
