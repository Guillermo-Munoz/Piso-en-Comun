import '../../../l10n/l10n.dart';
import '../domain/issue.dart';

String? validateIssueTitle(String? value, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  final title = (value ?? '').trim();
  if (title.isEmpty) return t.issuesTitleRequired;
  if (title.runes.length > maxIssueTitleLength) {
    return t.issuesTitleTooLong(maxIssueTitleLength);
  }
  return null;
}

String? validateIssueDescription(String? value, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  if ((value ?? '').trim().runes.length > maxIssueDescriptionLength) {
    return t.issuesDescriptionTooLong(maxIssueDescriptionLength);
  }
  return null;
}
