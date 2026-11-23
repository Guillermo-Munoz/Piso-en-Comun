/// The signed in account, as the rest of the app sees it.
class AppUser {
  const AppUser({required this.id, required this.email});

  final String id;
  final String email;

  @override
  bool operator ==(Object other) =>
      other is AppUser && other.id == id && other.email == email;

  @override
  int get hashCode => Object.hash(id, email);
}

/// Why a session ended without the user asking for it.
enum SessionEndReason { expired }

sealed class AuthStatus {
  const AuthStatus();
}

final class SignedIn extends AuthStatus {
  const SignedIn(this.user);

  final AppUser user;
}

final class SignedOut extends AuthStatus {
  const SignedOut({this.reason});

  /// Null when there was no session or the user signed out on purpose.
  final SessionEndReason? reason;
}
