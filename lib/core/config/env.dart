/// Thrown when a required compile-time variable was not provided.
class MissingEnvError extends Error {
  MissingEnvError(this.variable);

  final String variable;

  @override
  String toString() =>
      'Missing $variable. Run the app with '
      '--dart-define-from-file=env/dev.json (see env/dev.example.json).';
}

/// Public client configuration. Only the URL and the publishable key belong
/// here: secret keys must never reach the app.
class Env {
  const Env._({
    required this.supabaseUrl,
    required this.supabasePublishableKey,
  });

  factory Env.fromValues({
    required String supabaseUrl,
    required String supabasePublishableKey,
  }) {
    if (supabaseUrl.isEmpty) throw MissingEnvError('SUPABASE_URL');
    if (supabasePublishableKey.isEmpty) {
      throw MissingEnvError('SUPABASE_PUBLISHABLE_KEY');
    }
    return Env._(
      supabaseUrl: supabaseUrl,
      supabasePublishableKey: supabasePublishableKey,
    );
  }

  /// Reads the values passed with `--dart-define-from-file`.
  factory Env.fromEnvironment() => Env.fromValues(
    supabaseUrl: const String.fromEnvironment('SUPABASE_URL'),
    supabasePublishableKey: const String.fromEnvironment(
      'SUPABASE_PUBLISHABLE_KEY',
    ),
  );

  final String supabaseUrl;
  final String supabasePublishableKey;
}
