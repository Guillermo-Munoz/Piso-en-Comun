import 'dart:async';

import 'package:piso_en_comun/features/auth/domain/auth_repository.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';

/// In-memory [AuthRepository] for tests. [signInCompleter] lets a test hold
/// a sign in open to observe the "submitting" state.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository([AuthStatus initial = const SignedOut()])
    : _status = initial;

  final _controller = StreamController<AuthStatus>.broadcast();
  AuthStatus _status;
  int signInCalls = 0;
  Completer<void>? signInCompleter;

  void emit(AuthStatus status) {
    _status = status;
    _controller.add(status);
  }

  @override
  AuthStatus get currentStatus => _status;

  @override
  Stream<AuthStatus> watchStatus() => _controller.stream;

  @override
  Future<void> signIn({required String email, required String password}) async {
    signInCalls++;
    await signInCompleter?.future;
  }

  @override
  Future<SignUpResult> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async => SignUpResult.needsEmailConfirmation;

  @override
  Future<void> requestPasswordReset(String email) async {}

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {}

  @override
  Future<void> signOut() async => emit(const SignedOut());
}
