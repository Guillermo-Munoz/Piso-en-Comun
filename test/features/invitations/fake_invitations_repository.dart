import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/invitations/domain/invitation.dart';
import 'package:piso_en_comun/features/invitations/domain/invitations_repository.dart';

/// In-memory [InvitationsRepository]. [acceptError] and [createError] make
/// the next call fail with that error.
class FakeInvitationsRepository implements InvitationsRepository {
  final invitations = <Invitation>[];
  final roleChanges = <(String, FlatRole)>[];
  Object? acceptError;
  Object? createError;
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
    if (createError case final error?) throw error;
    return CreatedInvitation(
      invitationId: 'i$createCalls',
      code: 'ABCDE-23456',
      expiresAt: DateTime(2026, 11, 30),
    );
  }

  @override
  Future<void> revoke(String invitationId) async {}

  @override
  Future<JoinResult> accept(String code) async {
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
