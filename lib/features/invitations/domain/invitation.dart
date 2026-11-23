import '../../flats/domain/flat.dart';

enum InvitationStatus { pending, used, revoked, expired }

class Invitation {
  const Invitation({
    required this.id,
    required this.email,
    required this.role,
    required this.createdAt,
    required this.expiresAt,
    this.usedAt,
    this.revokedAt,
  });

  final String id;
  final String email;
  final FlatRole role;
  final DateTime createdAt;
  final DateTime expiresAt;
  final DateTime? usedAt;
  final DateTime? revokedAt;

  /// Used and revoked are final states; an open invitation expires after
  /// [expiresAt].
  InvitationStatus statusAt(DateTime now) {
    if (usedAt != null) return InvitationStatus.used;
    if (revokedAt != null) return InvitationStatus.revoked;
    if (!now.isBefore(expiresAt)) return InvitationStatus.expired;
    return InvitationStatus.pending;
  }
}

/// Returned once when an invitation is created: the server only keeps a
/// hash, so [code] cannot be shown again later.
class CreatedInvitation {
  const CreatedInvitation({
    required this.invitationId,
    required this.code,
    required this.expiresAt,
  });

  final String invitationId;
  final String code;
  final DateTime expiresAt;
}

class JoinResult {
  const JoinResult({
    required this.flatId,
    required this.role,
    required this.alreadyMember,
  });

  final String flatId;
  final FlatRole role;

  /// True when the account had already joined (for example, the same
  /// invitation accepted from another device).
  final bool alreadyMember;
}

/// Same normalization as `private.normalize_invitation_code` on the server.
String normalizeInvitationCode(String code) =>
    code.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
