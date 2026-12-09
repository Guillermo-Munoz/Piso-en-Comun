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

  /// A QR invitation: no email, single use, valid [qrInvitationLifetime].
  /// It revokes the flat's previous open QR invitation.
  Future<CreatedInvitation> createQr({
    required String flatId,
    required FlatRole role,
  });

  /// Emails [code] to the invitation's address. Only works right after
  /// [create], the only moment the code is known; throws when sending fails.
  Future<void> sendInvitationEmail({
    required String invitationId,
    required String code,
  });

  Future<void> revoke(String invitationId);

  Future<JoinResult> accept(String code);

  Future<void> changeMemberRole({
    required String flatId,
    required String userId,
    required FlatRole role,
  });
}
