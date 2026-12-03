import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piso_en_comun/features/auth/data/google_id_token_source.dart';
import 'package:piso_en_comun/features/auth/data/supabase_auth_repository.dart';
import 'package:piso_en_comun/features/auth/domain/auth_failure.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _base = 'https://project.test';
const _json = {'content-type': 'application/json'};

/// Google's side of the sign in: hands back [idToken], nothing when the
/// user closes the account picker, or fails with [error].
class _FakeGoogle implements GoogleIdTokenSource {
  _FakeGoogle({this.idToken, this.error});

  final String? idToken;
  final Object? error;
  int calls = 0;

  @override
  Future<String?> obtainIdToken() async {
    calls++;
    if (error case final error?) throw error;
    return idToken;
  }
}

Map<String, Object?> _session() => {
  'access_token': 'access',
  'token_type': 'bearer',
  'expires_in': 3600,
  'expires_at': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600,
  'refresh_token': 'refresh',
  'user': {
    'id': 'user-1',
    'aud': 'authenticated',
    'email': 'guille@gmail.test',
    'app_metadata': {'provider': 'google'},
    'user_metadata': {'full_name': 'Guille'},
    'created_at': '2026-12-03T10:00:00Z',
  },
};

void main() {
  late List<http.Request> requests;

  SupabaseAuthRepository repository(
    GoogleIdTokenSource google, {
    http.Response Function()? answer,
  }) {
    final client = MockClient((request) async {
      requests.add(request);
      final response =
          answer?.call() ??
          http.Response(jsonEncode(_session()), 200, headers: _json);
      return http.Response.bytes(
        response.bodyBytes,
        response.statusCode,
        headers: response.headers,
        request: request,
      );
    });
    return SupabaseAuthRepository(
      SupabaseClient(
        _base,
        'sb_publishable_test',
        httpClient: client,
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      ),
      google: google,
    );
  }

  setUp(() => requests = []);

  test('the Google ID token signs in to Supabase', () async {
    final repo = repository(_FakeGoogle(idToken: 'google-id-token'));

    final signedIn = await repo.signInWithGoogle();

    expect(signedIn, isTrue);
    final request = requests.single;
    expect(request.url.path, '/auth/v1/token');
    expect(request.url.queryParameters['grant_type'], 'id_token');
    final body = jsonDecode(request.body) as Map<String, Object?>;
    expect(body['provider'], 'google');
    expect(body['id_token'], 'google-id-token');
    expect(
      repo.currentStatus,
      isA<SignedIn>().having(
        (s) => s.user,
        'user',
        const AppUser(id: 'user-1', email: 'guille@gmail.test'),
      ),
    );
  });

  test('closing the account picker is not an error', () async {
    final repo = repository(_FakeGoogle());

    final signedIn = await repo.signInWithGoogle();

    expect(signedIn, isFalse);
    expect(requests, isEmpty);
    expect(repo.currentStatus, isA<SignedOut>());
  });

  test('a failure on Google\'s side is reported to the user', () async {
    final repo = repository(
      _FakeGoogle(error: const GoogleSignInFailure('provider misconfigured')),
    );

    await expectLater(
      repo.signInWithGoogle(),
      throwsA(
        isA<AuthFailureException>().having(
          (e) => e.failure,
          'failure',
          AuthFailure.googleFailed,
        ),
      ),
    );
    expect(requests, isEmpty);
  });

  test('a token Supabase refuses is reported to the user', () async {
    final repo = repository(
      _FakeGoogle(idToken: 'google-id-token'),
      answer: () => http.Response(
        jsonEncode({
          'code': 400,
          'error_code': 'provider_disabled',
          'msg':
              'Provider (issuer "https://accounts.google.com") is not enabled',
        }),
        400,
        headers: _json,
      ),
    );

    await expectLater(
      repo.signInWithGoogle(),
      throwsA(isA<AuthFailureException>()),
    );
    expect(repo.currentStatus, isA<SignedOut>());
  });
}
