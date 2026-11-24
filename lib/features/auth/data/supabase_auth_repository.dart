import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_status.dart';
import 'auth_error_mapping.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  GoTrueClient get _auth => _client.auth;

  @override
  AuthStatus get currentStatus => _statusFor(_auth.currentSession, null);

  @override
  Stream<AuthStatus> watchStatus() => _auth.onAuthStateChange
      // A failed token refresh is also reported as a stream error; the
      // matching signedOut event already carries the reason.
      .handleError((Object _) {})
      .map((state) => _statusFor(state.session, state.signOutReason));

  AuthStatus _statusFor(Session? session, SignOutReason? reason) {
    final user = session?.user;
    if (user != null) {
      return SignedIn(AppUser(id: user.id, email: user.email ?? ''));
    }
    return switch (reason) {
      SignOutReason.sessionExpired || SignOutReason.sessionMissing =>
        const SignedOut(reason: SessionEndReason.expired),
      _ => const SignedOut(),
    };
  }

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(
        () => _auth.signInWithPassword(email: email.trim(), password: password),
      );

  @override
  Future<SignUpResult> signUp({
    required String email,
    required String password,
    required String displayName,
  }) => _guard(() async {
    final response = await _auth.signUp(
      email: email.trim(),
      password: password,
      data: {'display_name': displayName.trim()},
    );
    // With email confirmation on, Supabase answers an already registered
    // email with a fake user without identities instead of an error.
    if (response.user?.identities?.isEmpty ?? false) {
      throw const AuthFailureException(AuthFailure.emailAlreadyRegistered);
    }
    return response.session == null
        ? SignUpResult.needsEmailConfirmation
        : SignUpResult.signedIn;
  });

  @override
  Future<void> requestPasswordReset(String email) =>
      _guard(() => _auth.resetPasswordForEmail(email.trim()));

  @override
  Future<void> verifyRecoveryCode({
    required String email,
    required String code,
  }) => _guard(
    () => _auth.verifyOTP(
      type: OtpType.recovery,
      email: email.trim(),
      token: code.trim(),
    ),
  );

  @override
  Future<void> updatePassword(String newPassword) =>
      _guard(() => _auth.updateUser(UserAttributes(password: newPassword)));

  @override
  Future<void> signOut() => _guard(() async {
    // Close realtime subscriptions so the next account gets no events
    // meant for the previous one.
    await _client.removeAllChannels();
    await _auth.signOut();
  });

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthFailureException {
      rethrow;
    } on AuthException catch (error) {
      throw AuthFailureException(authFailureFromException(error));
    } on http.ClientException {
      throw const AuthFailureException(AuthFailure.network);
    } on TimeoutException {
      throw const AuthFailureException(AuthFailure.network);
    }
  }
}
