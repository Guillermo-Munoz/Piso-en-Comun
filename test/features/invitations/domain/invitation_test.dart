import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/invitations/domain/invitation.dart';

Invitation _invitation({DateTime? usedAt, DateTime? revokedAt}) => Invitation(
  id: 'i1',
  email: 'ana@test.local',
  role: FlatRole.editor,
  createdAt: DateTime(2026, 11, 1),
  expiresAt: DateTime(2026, 11, 8),
  usedAt: usedAt,
  revokedAt: revokedAt,
);

void main() {
  final beforeExpiry = DateTime(2026, 11, 5);
  final afterExpiry = DateTime(2026, 11, 9);

  test('an open invitation is pending until it expires', () {
    expect(_invitation().statusAt(beforeExpiry), InvitationStatus.pending);
    expect(_invitation().statusAt(afterExpiry), InvitationStatus.expired);
  });

  test('used and revoked invitations keep that status after expiry', () {
    final used = _invitation(usedAt: DateTime(2026, 11, 2));
    final revoked = _invitation(revokedAt: DateTime(2026, 11, 2));
    expect(used.statusAt(afterExpiry), InvitationStatus.used);
    expect(revoked.statusAt(afterExpiry), InvitationStatus.revoked);
  });

  test('codes are normalized the same way as on the server', () {
    expect(normalizeInvitationCode(' abcde-23456 '), 'ABCDE23456');
    expect(normalizeInvitationCode('ABCDE 23456'), 'ABCDE23456');
  });
}
