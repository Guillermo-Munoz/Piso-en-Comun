import 'auth_status.dart';

enum SignUpResult { signedIn, needsEmailConfirmation }

/// Account operations. Implementations throw [AuthFailureException] for any
/// failure the user should see.
abstract interface class AuthRepository {
  AuthStatus get currentStatus;

  Stream<AuthStatus> watchStatus();

  Future<void> signIn({required String email, required String password});

  /// Signs in, or creates the account the first time, with a Google
  /// account. Returns false when the user closes Google's account picker.
  Future<bool> signInWithGoogle();

  Future<SignUpResult> signUp({
    required String email,
    required String password,
    required String displayName,
  });

  /// Sends an email with a one-time code to reset the password.
  Future<void> requestPasswordReset(String email);

  /// Verifies the emailed recovery [code]. The code is single use and leaves
  /// the user signed in, so [updatePassword] is a separate step that can be
  /// retried on its own.
  Future<void> verifyRecoveryCode({
    required String email,
    required String code,
  });

  Future<void> updatePassword(String newPassword);

  Future<void> signOut();

  /// Deletes the signed-in account and signs out. Flats with no other active
  /// member are deleted with their files; shared flats keep the history under
  /// an anonymized name.
  Future<void> deleteAccount();
}
