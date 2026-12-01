/// Breakdowns (averías) reported in a flat: what they hold, how they are
/// ordered and which values are accepted. Pure Dart.
library;

enum IssueStatus {
  pending('pending'),
  fixed('fixed');

  const IssueStatus(this.dbValue);

  final String dbValue;

  static IssueStatus parse(String value) => values.firstWhere(
    (status) => status.dbValue == value,
    orElse: () => throw ArgumentError.value(value, 'value', 'unknown status'),
  );
}

class FlatIssue {
  const FlatIssue({
    required this.id,
    required this.flatId,
    required this.createdBy,
    required this.title,
    required this.status,
    required this.createdAt,
    this.description,
    this.photoPath,
    this.fixedAt,
    this.fixedBy,
  });

  final String id;
  final String flatId;
  final String createdBy;
  final String title;
  final String? description;

  /// `<flatId>/<id>` in the photos bucket, or null without a photo.
  final String? photoPath;
  final IssueStatus status;
  final DateTime? fixedAt;
  final String? fixedBy;
  final DateTime createdAt;

  bool get isFixed => status == IssueStatus.fixed;
}

/// What the user typed for a new breakdown. [id] is generated once per form,
/// so a retry targets the same photo and the same breakdown.
class IssueDraft {
  const IssueDraft({
    required this.id,
    required this.flatId,
    required this.title,
    this.description,
  });

  final String id;
  final String flatId;
  final String title;
  final String? description;
}

String issuePhotoPath(String flatId, String issueId) => '$flatId/$issueId';

/// Pending breakdowns first, then fixed ones; newest first within each.
List<FlatIssue> sortIssues(Iterable<FlatIssue> issues) =>
    [...issues]..sort((a, b) {
      if (a.isFixed != b.isFixed) return a.isFixed ? 1 : -1;
      final byDate = b.createdAt.compareTo(a.createdAt);
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });

/// Same limits as the database checks (char_length counts code points,
/// which Dart exposes as runes).
const maxIssueTitleLength = 100;
const maxIssueDescriptionLength = 1000;

String? validateIssueTitle(String? value) {
  final title = (value ?? '').trim();
  if (title.isEmpty) return 'Di qué se ha roto.';
  if (title.runes.length > maxIssueTitleLength) {
    return 'El título no puede superar los $maxIssueTitleLength caracteres.';
  }
  return null;
}

String? validateIssueDescription(String? value) {
  if ((value ?? '').trim().runes.length > maxIssueDescriptionLength) {
    return 'La descripción no puede superar los '
        '$maxIssueDescriptionLength caracteres.';
  }
  return null;
}
