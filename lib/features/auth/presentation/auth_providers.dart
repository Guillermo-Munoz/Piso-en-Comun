import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/google_id_token_source.dart';
import '../data/supabase_auth_repository.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_status.dart';

/// "Continuar con Google" shows only in builds given a Google client ID, and
/// only on Android: it is the only platform with a Google OAuth client set
/// up (iOS would also need its own client ID and URL scheme).
final googleSignInAvailableProvider = Provider<bool>(
  (ref) =>
      googleWebClientId.isNotEmpty &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android,
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(
    Supabase.instance.client,
    google: ref.watch(googleSignInAvailableProvider)
        ? PluginGoogleIdTokenSource(googleWebClientId)
        : null,
  ),
);

class AuthStatusNotifier extends Notifier<AuthStatus> {
  @override
  AuthStatus build() {
    final repository = ref.watch(authRepositoryProvider);
    final subscription = repository.watchStatus().listen(
      (status) => state = status,
    );
    ref.onDispose(subscription.cancel);
    return repository.currentStatus;
  }
}

final authStatusProvider = NotifierProvider<AuthStatusNotifier, AuthStatus>(
  AuthStatusNotifier.new,
);

/// The signed in user, or null. Every provider holding account data watches
/// this one, so its state is rebuilt (and the old data dropped) whenever the
/// account changes or signs out.
final currentUserProvider = Provider<AppUser?>(
  (ref) => switch (ref.watch(authStatusProvider)) {
    SignedIn(:final user) => user,
    SignedOut() => null,
  },
);

class AuthController {
  AuthController(this._repository);

  final AuthRepository _repository;

  Future<void> signOut() => _repository.signOut();

  Future<void> deleteAccount() => _repository.deleteAccount();
}

final authControllerProvider = Provider<AuthController>(
  (ref) => AuthController(ref.watch(authRepositoryProvider)),
);
