import 'dart:async';

import 'package:piso_en_comun/core/photos/photo_picker.dart';
import 'package:piso_en_comun/features/issues/domain/issue.dart';
import 'package:piso_en_comun/features/issues/domain/issues_repository.dart';

/// One report as the repository received it.
typedef ReportCall = ({IssueDraft draft, PickedPhoto? photo});

/// In-memory [IssuesRepository]. Reports, status changes and deletions
/// change [issues], so reloads show them.
class FakeIssuesRepository implements IssuesRepository {
  FakeIssuesRepository([List<FlatIssue>? issues]) : issues = issues ?? [];

  List<FlatIssue> issues;
  final reports = <ReportCall>[];
  final statusChanges = <(String, bool)>[];
  final deleted = <String>[];
  final signedPaths = <String>[];

  /// Errors thrown by the next reports, in order.
  final reportErrors = <Object>[];

  @override
  Future<List<FlatIssue>> fetchIssues(String flatId) async =>
      sortIssues(issues);

  @override
  Future<void> report(
    IssueDraft draft, {
    PickedPhoto? photo,
    required void Function(double progress) onProgress,
  }) async {
    reports.add((draft: draft, photo: photo));
    if (photo != null) {
      for (final step in const [0.5, 1.0]) {
        onProgress(step);
        await Future<void>.delayed(Duration.zero);
      }
    }
    if (reportErrors.isNotEmpty) throw reportErrors.removeAt(0);
    issues.add(
      FlatIssue(
        id: draft.id,
        flatId: draft.flatId,
        createdBy: 'ana',
        title: draft.title.trim(),
        description: draft.description,
        photoPath: photo == null
            ? null
            : issuePhotoPath(draft.flatId, draft.id),
        status: IssueStatus.pending,
        createdAt: DateTime(2026, 10, 1),
      ),
    );
  }

  @override
  Future<void> setFixed(FlatIssue issue, bool fixed) async {
    statusChanges.add((issue.id, fixed));
    issues = [
      for (final i in issues)
        i.id == issue.id
            ? FlatIssue(
                id: i.id,
                flatId: i.flatId,
                createdBy: i.createdBy,
                title: i.title,
                description: i.description,
                photoPath: i.photoPath,
                status: fixed ? IssueStatus.fixed : IssueStatus.pending,
                fixedAt: fixed ? DateTime(2026, 10, 2) : null,
                fixedBy: fixed ? 'ana' : null,
                createdAt: i.createdAt,
              )
            : i,
    ];
  }

  @override
  Future<void> delete(FlatIssue issue) async {
    deleted.add(issue.id);
    issues = [
      for (final i in issues)
        if (i.id != issue.id) i,
    ];
  }

  @override
  Future<Uri> photoUrl(String path) async {
    signedPaths.add(path);
    return Uri.parse('https://example.test/signed/$path');
  }
}

FlatIssue testIssue({
  String id = 'i1',
  String createdBy = 'ana',
  String title = 'Grifo roto',
  String? description,
  String? photoPath,
  IssueStatus status = IssueStatus.pending,
  DateTime? createdAt,
}) => FlatIssue(
  id: id,
  flatId: 'flat-1',
  createdBy: createdBy,
  title: title,
  description: description,
  photoPath: photoPath,
  status: status,
  fixedAt: status == IssueStatus.fixed ? DateTime(2026, 10, 3) : null,
  fixedBy: status == IssueStatus.fixed ? 'paula' : null,
  createdAt: createdAt ?? DateTime(2026, 10, 1),
);
