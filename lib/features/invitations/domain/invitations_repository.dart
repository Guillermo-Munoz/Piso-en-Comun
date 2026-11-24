import '../../flats/domain/flat.dart';
import 'invitation.dart';

abstract interface class InvitationsRepository {
  /// Invitations of a flat, newest first. Only the owner receives any.
  Future<List<Invitation>> fetchInvitations(String flatId);

  Future<CreatedInvitation> create({
    required String flatId,
    required String email,
    required FlatRole role,
  });

  Future<void> revoke(String invitationId);

  Future<JoinResult> accept(String code);

  Future<void> changeMemberRole({
    required String flatId,
    required String userId,
    required FlatRole role,
  });
}
