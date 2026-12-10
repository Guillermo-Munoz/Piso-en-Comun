import '../../../l10n/l10n.dart';
import '../domain/auth_failure.dart';

/// The message for a failed sign-in, sign-up or recovery step, in the app's
/// language.
String authFailureMessage(AuthFailure failure) {
  final l10n = currentL10n;
  return switch (failure) {
    AuthFailure.invalidCredentials => l10n.authFailureInvalidCredentials,
    AuthFailure.emailNotConfirmed => l10n.authFailureEmailNotConfirmed,
    AuthFailure.emailAlreadyRegistered =>
      l10n.authFailureEmailAlreadyRegistered,
    AuthFailure.weakPassword => l10n.authFailureWeakPassword,
    AuthFailure.samePassword => l10n.authFailureSamePassword,
    AuthFailure.invalidEmail => l10n.coreErrorInvalidEmail,
    AuthFailure.invalidOrExpiredCode => l10n.authFailureInvalidOrExpiredCode,
    AuthFailure.accountBlocked => l10n.authFailureAccountBlocked,
    AuthFailure.rateLimited => l10n.authFailureRateLimited,
    AuthFailure.sessionExpired => l10n.coreErrorSessionExpired,
    AuthFailure.network => l10n.coreErrorNoConnection,
    AuthFailure.googleFailed => l10n.authFailureGoogleFailed,
    AuthFailure.unknown => l10n.coreErrorUnknown,
  };
}
