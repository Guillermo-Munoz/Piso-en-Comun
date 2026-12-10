import '../../../l10n/l10n.dart';
import '../domain/flat.dart';

/// The role's name in the app's language. Widgets pass `context.l10n`;
/// code without a context gets [currentL10n].
String roleLabel(FlatRole role, [AppLocalizations? l10n]) {
  final texts = l10n ?? currentL10n;
  return switch (role) {
    FlatRole.owner => texts.flatsRoleOwner,
    FlatRole.editor => texts.flatsRoleEditor,
    FlatRole.reader => texts.flatsRoleReader,
  };
}
