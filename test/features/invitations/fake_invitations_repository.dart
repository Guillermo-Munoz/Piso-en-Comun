import 'dart:async';

import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/invitations/domain/invitation.dart';
import 'package:piso_en_comun/features/invitations/domain/invitations_repository.dart';

/// In-memory [InvitationsRepository]. [acceptError], [createError] and
/// [sendEmailError] make the next call fail with that error.
class FakeInvitationsRepository implements InvitationsRepository {
  final invitations = <Invitation>[];
  final roleChanges = <(String, FlatRole)>[];

  /// (invitationId, code) of every email requested.
  final sentEmails = <(String, String)>[];

  /// Every code passed to [accept], as given.
  final acceptedCodes = <String>[];
  Object? acceptError;
  Object? createError;
  Object? sendEmailError;

  /// When set, [create] waits for it, so a test can tap again meanwhile.
  Completer<void>? createGate;
  int createCalls = 0;
  JoinResult joinResult = const JoinResult(
    flatId: 'flat-1',
    role: FlatRole.editor,
    alreadyMember: false,
  );

  @override
  Future<List<Invitation>> fetchInvitations(String flatId) async => invitations;

  @override
  Future<CreatedInvitation> create({
    required String flatId,
    required String email,
    required FlatRole role,
  }) async {
    createCalls++;
    await createGate?.future;
    if (createError case final error?) throw error;
    return CreatedInvitation(
      invitationId: 'i$createCalls',
      code: 'ABCDE-23456',
      expiresAt: DateTime(2026, 11, 30),
    );
  }

  /// (flatId, role) of every QR invitation created.
  final qrCreations = <(String, FlatRole)>[];

  @override
  Future<CreatedInvitation> createQr({
    required String flatId,
    required FlatRole role,
  }) async {
    qrCreations.add((flatId, role));
    return CreatedInvitation(
      invitationId: 'qr${qrCreations.length}',
      code: 'QRCDE-2345${qrCreations.length}',
      expiresAt: DateTime.now().add(qrInvitationLifetime),
    );
  }

  @override
  Future<void> sendInvitationEmail({
    required String invitationId,
    required String code,
  }) async {
    sentEmails.add((invitationId, code));
    if (sendEmailError case final error?) throw error;
  }

  @override
  Future<void> revoke(String invitationId) async {}

  @override
  Future<JoinResult> accept(String code) async {
    acceptedCodes.add(code);
    if (acceptError case final error?) throw error;
    return joinResult;
  }

  @override
  Future<void> changeMemberRole({
    required String flatId,
    required String userId,
    required FlatRole role,
  }) async => roleChanges.add((userId, role));
}
