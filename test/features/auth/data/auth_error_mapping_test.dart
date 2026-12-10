import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/auth/data/auth_error_mapping.dart';
import 'package:piso_en_comun/features/auth/domain/auth_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('maps Supabase Auth error codes to app failures', () {
    const cases = {
      'invalid_credentials': AuthFailure.invalidCredentials,
      'email_not_confirmed': AuthFailure.emailNotConfirmed,
      'user_already_exists': AuthFailure.emailAlreadyRegistered,
      'email_exists': AuthFailure.emailAlreadyRegistered,
      'weak_password': AuthFailure.weakPassword,
      'same_password': AuthFailure.samePassword,
      'email_address_invalid': AuthFailure.invalidEmail,
      'over_email_send_rate_limit': AuthFailure.rateLimited,
      'over_request_rate_limit': AuthFailure.rateLimited,
      'otp_expired': AuthFailure.invalidOrExpiredCode,
      'user_banned': AuthFailure.accountBlocked,
      'session_expired': AuthFailure.sessionExpired,
      'refresh_token_not_found': AuthFailure.sessionExpired,
    };
    for (final MapEntry(key: code, value: failure) in cases.entries) {
      expect(
        authFailureFromException(AuthException('x', code: code)),
        failure,
        reason: code,
      );
    }
  });

  test('an HTTP 429 without a known code is a rate limit', () {
    expect(
      authFailureFromException(const AuthException('x', statusCode: '429')),
      AuthFailure.rateLimited,
    );
  });

  test('anything else is unknown', () {
    expect(
      authFailureFromException(const AuthException('x', code: 'something')),
      AuthFailure.unknown,
    );
  });
}
