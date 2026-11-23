import 'package:supabase_flutter/supabase_flutter.dart';

const _expiredAuthCodes = {
  'session_expired',
  'session_not_found',
  'refresh_token_not_found',
  'refresh_token_already_used',
};

// PostgREST rejects a request whose JWT is invalid or expired with these.
const _expiredPostgrestCodes = {'PGRST301', 'PGRST303'};

/// Whether [error] means the session is no longer valid and the user has to
/// sign in again.
bool isSessionExpiredError(Object error) => switch (error) {
  AuthException(:final code) => _expiredAuthCodes.contains(code),
  PostgrestException(:final code) => _expiredPostgrestCodes.contains(code),
  _ => false,
};
