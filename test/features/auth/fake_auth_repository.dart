import 'dart:async';

import 'package:piso_en_comun/features/auth/domain/auth_failure.dart';
import 'package:piso_en_comun/features/auth/domain/auth_repository.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';

/// In-memory [AuthRepository] for tests. [signInCompleter] holds a sign in
/// open to observe the "submitting" state; the failure queues make the next
/// calls fail with the given [AuthFailure].
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository([AuthStatus initial = const SignedOut()])
    : _status = initial;

  final _controller = StreamController<AuthStatus>.broadcast();
  AuthStatus _status;
  int signInCalls = 0;
  int verifyRecoveryCodeCalls = 0;
  int updatePasswordCalls = 0;
  Completer<void>? signInCompleter;
  SignUpResult signUpResult = SignUpResult.needsEmailConfirmation;
  final updatePasswordFailures = <AuthFailure>[];
  final signOutFailures = <AuthFailure>[];
  int deleteAccountCalls = 0;
  final deleteAccountFailures = <AuthFailure>[];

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

  /// What the next Google sign in does: true signs in as
  /// [googleAccount], false is the user closing the picker.
  bool googleResult = true;
  AppUser googleAccount = const AppUser(id: 'google', email: 'g@gmail.test');
  final googleFailures = <AuthFailure>[];
  int googleCalls = 0;

  @override
  Future<bool> signInWithGoogle() async {
    googleCalls++;
    if (googleFailures.isNotEmpty) {
      throw AuthFailureException(googleFailures.removeAt(0));
    }
    if (googleResult) emit(SignedIn(googleAccount));
    return googleResult;
  }

  @override
  Future<SignUpResult> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async => signUpResult;

  @override
  Future<void> requestPasswordReset(String email) async {}

  @override
  Future<void> verifyRecoveryCode({
    required String email,
    required String code,
  }) async {
    verifyRecoveryCodeCalls++;
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    updatePasswordCalls++;
    if (updatePasswordFailures.isNotEmpty) {
      throw AuthFailureException(updatePasswordFailures.removeAt(0));
    }
  }

  @override
  Future<void> signOut() async {
    if (signOutFailures.isNotEmpty) {
      throw AuthFailureException(signOutFailures.removeAt(0));
    }
    emit(const SignedOut());
  }

  @override
  Future<void> deleteAccount() async {
    deleteAccountCalls++;
    if (deleteAccountFailures.isNotEmpty) {
      throw AuthFailureException(deleteAccountFailures.removeAt(0));
    }
    emit(const SignedOut());
  }
}
