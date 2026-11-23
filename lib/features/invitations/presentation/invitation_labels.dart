import '../domain/invitation.dart';

String invitationStatusLabel(InvitationStatus status) => switch (status) {
  InvitationStatus.pending => 'Pendiente',
  InvitationStatus.used => 'Aceptada',
  InvitationStatus.revoked => 'Revocada',
  InvitationStatus.expired => 'Caducada',
};

String? validateInvitationCode(String? value) {
  final code = normalizeInvitationCode(value ?? '');
  if (code.isEmpty) return 'Introduce el código de la invitación.';
  if (code.length != 10) {
    return 'El código tiene 10 letras y números, como ABCDE-23456.';
  }
  return null;
}
