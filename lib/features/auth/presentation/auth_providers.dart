import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase_auth_repository.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_status.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(Supabase.instance.client),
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
