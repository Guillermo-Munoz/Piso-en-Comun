import 'auth_status.dart';

enum SignUpResult { signedIn, needsEmailConfirmation }

/// Account operations. Implementations throw [AuthFailureException] for any
/// failure the user should see.
abstract interface class AuthRepository {
  AuthStatus get currentStatus;

  Stream<AuthStatus> watchStatus();

  Future<void> signIn({required String email, required String password});

  Future<SignUpResult> signUp({
    required String email,
    required String password,
    required String displayName,
  });

  /// Sends an email with a one-time code to reset the password.
  Future<void> requestPasswordReset(String email);

  /// Verifies the emailed [code] and sets [newPassword]. Leaves the user
  /// signed in.
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });

  Future<void> signOut();
}
