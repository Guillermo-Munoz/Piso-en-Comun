import 'dart:async';
import 'dart:developer' as developer;

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../documents/data/supabase_documents_repository.dart'
    show documentsBucket;
import '../../flats/data/supabase_flats_repository.dart' show flatCoversBucket;
import '../../issues/data/supabase_issues_repository.dart'
    show issuePhotosBucket;
import '../../profile/data/supabase_profile_repository.dart'
    show profilePhotosBucket;
import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_status.dart';
import 'auth_error_mapping.dart';
import 'google_id_token_source.dart';

/// Buckets whose files live under `<flat_id>/`: emptied for the flats an
/// account deletion removes entirely.
const _flatBuckets = [documentsBucket, flatCoversBucket, issuePhotosBucket];

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client, {GoogleIdTokenSource? google})
    : _google = google;

  final SupabaseClient _client;

  /// Null in builds without Google sign in.
  final GoogleIdTokenSource? _google;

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
  Future<bool> signInWithGoogle() async {
    final google = _google;
    if (google == null) {
      throw const AuthFailureException(AuthFailure.googleFailed);
    }
    final String? idToken;
    try {
      idToken = await google.obtainIdToken();
    } on GoogleSignInFailure catch (error) {
      developer.log('Google sign in failed', name: 'auth', error: error);
      throw const AuthFailureException(AuthFailure.googleFailed);
    }
    if (idToken == null) return false;

    return _guard(() async {
      try {
        // The first time, this also creates the account: no password and
        // no confirmation email, Google has already verified the address.
        await _auth.signInWithIdToken(
          provider: OAuthProvider.google,
          idToken: idToken!,
        );
      } on AuthException catch (error) {
        developer.log('Google token refused', name: 'auth', error: error);
        final failure = authFailureFromException(error);
        // A refused token is almost always a setup problem, not something
        // the generic message would help with.
        throw AuthFailureException(
          failure == AuthFailure.unknown ? AuthFailure.googleFailed : failure,
        );
      }
      return true;
    });
  }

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

  @override
  Future<void> deleteAccount() => _guard(() async {
    // Files first: delete_my_account deletes these flats, and afterwards no
    // one could reach their folders. Removing a page at a time also covers
    // folders with more files than one listing returns.
    final soloFlats = (await _client.rpc('account_deletion_solo_flats') as List)
        .cast<String>();
    for (final (flatId, bucketId) in [
      for (final flatId in soloFlats)
        for (final bucketId in _flatBuckets) (flatId, bucketId),
    ]) {
      final bucket = _client.storage.from(bucketId);
      while (true) {
        final files = await bucket.list(path: flatId);
        if (files.isEmpty) break;
        final removed = await bucket.remove([
          for (final file in files) '$flatId/${file.name}',
        ]);
        // Storage reports a delete that policies refused as an empty result,
        // not an error: stop instead of listing the same files forever.
        if (removed.isEmpty) {
          throw const StorageException('files_not_removed', statusCode: '403');
        }
      }
    }
    await _removeProfilePhoto();
    await _client.rpc('delete_my_account');
    // The server already revoked every session with the user; only the
    // local one is left to clear.
    await _client.removeAllChannels();
    await _auth.signOut(scope: SignOutScope.local);
  });

  /// Clears the profile photo and removes its file, right before the account
  /// goes: afterwards nobody could reach the user's folder. A failure here
  /// does not stop the deletion; the database also clears the photo of a
  /// deleted profile, so flatmates stop seeing it either way.
  Future<void> _removeProfilePhoto() async {
    try {
      final previous = await _client.rpc<String?>(
        'set_profile_photo',
        params: {'p_path': null},
      );
      if (previous != null) {
        await _client.storage.from(profilePhotosBucket).remove([previous]);
      }
    } catch (error) {
      developer.log(
        'Profile photo not removed before account deletion',
        name: 'auth',
        error: error,
      );
    }
  }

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
