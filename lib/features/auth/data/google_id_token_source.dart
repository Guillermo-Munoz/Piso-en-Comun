import 'package:google_sign_in/google_sign_in.dart';

/// The OAuth "Web application" client ID of the Google Cloud project whose
/// ID tokens Supabase accepts. Empty in builds without Google sign in, which
/// then never show the button.
const googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

/// Google's side of "Continuar con Google": the account picker and the ID
/// token it returns. An interface so the repository is tested without it.
abstract interface class GoogleIdTokenSource {
  /// The ID token of the chosen account, or null when the user closed the
  /// picker. Throws [GoogleSignInFailure] for any other problem.
  Future<String?> obtainIdToken();
}

class GoogleSignInFailure implements Exception {
  const GoogleSignInFailure(this.reason);

  final String reason;

  @override
  String toString() => 'GoogleSignInFailure($reason)';
}

/// [GoogleIdTokenSource] backed by the google_sign_in plugin (Android's
/// Credential Manager). No nonce is set: the plugin takes it only once per
/// run, and Supabase checks it only when the token carries one.
class PluginGoogleIdTokenSource implements GoogleIdTokenSource {
  PluginGoogleIdTokenSource(this.webClientId);

  final String webClientId;

  // The plugin must be initialised exactly once.
  late final Future<void> _ready = GoogleSignIn.instance.initialize(
    serverClientId: webClientId,
  );

  @override
  Future<String?> obtainIdToken() async {
    try {
      await _ready;
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: const ['email', 'profile'],
      );
      final idToken = account.authentication.idToken;
      if (idToken == null) throw const GoogleSignInFailure('no ID token');
      return idToken;
    } on GoogleSignInException catch (error) {
      return switch (error.code) {
        GoogleSignInExceptionCode.canceled ||
        GoogleSignInExceptionCode.interrupted => null,
        _ => throw GoogleSignInFailure(
          '${error.code.name}: ${error.description ?? ''}',
        ),
      };
    }
  }
}
