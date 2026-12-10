import '../../../l10n/l10n.dart';
import '../domain/document.dart';

String? validateDocumentTitle(String? value, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  final title = (value ?? '').trim();
  if (title.isEmpty) return t.documentsTitleRequired;
  if (title.runes.length > maxDocumentTitleLength) {
    return t.documentsTitleTooLong(maxDocumentTitleLength);
  }
  return null;
}

/// "900 B", "50,8 KB", "3,0 MB" ("50.8 KB" in English).
String formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  String decimal(double value) {
    final text = value.toStringAsFixed(1);
    return isEnglishChosen ? text : text.replaceAll('.', ',');
  }

  final kb = bytes / 1024;
  if (kb < 1024) return '${decimal(kb)} KB';
  return '${decimal(kb / 1024)} MB';
}

/// Why a picked file cannot be uploaded.
String documentProblemMessage(
  DocumentFileProblem problem, [
  AppLocalizations? l10n,
]) {
  final t = l10n ?? currentL10n;
  return switch (problem) {
    DocumentFileProblem.unsupportedType => t.coreErrorFileType,
    DocumentFileProblem.tooLarge => t.coreErrorFileTooLarge,
    DocumentFileProblem.empty => t.documentsFileEmpty,
  };
}
