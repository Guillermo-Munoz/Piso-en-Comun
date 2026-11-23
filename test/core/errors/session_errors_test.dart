import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/core/errors/session_errors.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('auth errors about a dead session count as an expired session', () {
    for (final code in [
      'session_expired',
      'session_not_found',
      'refresh_token_not_found',
      'refresh_token_already_used',
    ]) {
      expect(
        isSessionExpiredError(AuthException('x', code: code)),
        isTrue,
        reason: code,
      );
    }
  });

  test('PostgREST JWT errors count as an expired session', () {
    for (final code in ['PGRST301', 'PGRST303']) {
      expect(
        isSessionExpiredError(PostgrestException(message: 'x', code: code)),
        isTrue,
        reason: code,
      );
    }
  });

  test('other errors do not count as an expired session', () {
    expect(
      isSessionExpiredError(
        const AuthException('x', code: 'invalid_credentials'),
      ),
      isFalse,
    );
    expect(
      isSessionExpiredError(
        const PostgrestException(message: 'x', code: '42501'),
      ),
      isFalse,
    );
    expect(isSessionExpiredError(Exception('x')), isFalse);
  });
}
