/// Auth problems the user can understand and act on.
enum AuthFailure {
  invalidCredentials,
  emailNotConfirmed,
  emailAlreadyRegistered,
  weakPassword,
  samePassword,
  invalidEmail,
  invalidOrExpiredCode,
  rateLimited,
  sessionExpired,
  network,
  googleFailed,
  unknown,
}

class AuthFailureException implements Exception {
  const AuthFailureException(this.failure);

  final AuthFailure failure;

  @override
  String toString() => 'AuthFailureException($failure)';
}
