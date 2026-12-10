import '../../../l10n/l10n.dart';
import '../domain/invitation.dart';

/// The status's name in the app's language. Widgets pass `context.l10n`;
/// code without a context gets [currentL10n].
String invitationStatusLabel(
  InvitationStatus status, [
  AppLocalizations? l10n,
]) {
  final texts = l10n ?? currentL10n;
  return switch (status) {
    InvitationStatus.pending => texts.invitationsStatusPending,
    InvitationStatus.used => texts.invitationsStatusUsed,
    InvitationStatus.revoked => texts.invitationsStatusRevoked,
    InvitationStatus.expired => texts.invitationsStatusExpired,
  };
}

String? validateInvitationCode(String? value) {
  final code = normalizeInvitationCode(value ?? '');
  if (code.isEmpty) return currentL10n.invitationsCodeRequired;
  if (code.length != 10) return currentL10n.invitationsCodeInvalid;
  return null;
}
