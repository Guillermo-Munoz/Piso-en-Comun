import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/session_errors.dart';
import '../domain/auth_failure.dart';

// Error codes: https://supabase.com/docs/guides/auth/debugging/error-codes
const _failuresByCode = {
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
};

AuthFailure authFailureFromException(AuthException error) {
  if (isSessionExpiredError(error)) return AuthFailure.sessionExpired;
  final byCode = _failuresByCode[error.code];
  if (byCode != null) return byCode;
  if (error.statusCode == '429') return AuthFailure.rateLimited;
  return AuthFailure.unknown;
}
