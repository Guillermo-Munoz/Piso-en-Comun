import '../../../core/photos/photo_picker.dart';
import 'issue.dart';

abstract interface class IssuesRepository {
  /// Pending first, then fixed; newest first within each.
  Future<List<FlatIssue>> fetchIssues(String flatId);

  /// Uploads [photo] (skipped if it is already in Storage) and then creates
  /// the breakdown, which only points to a photo that exists. Safe to
  /// repeat after a failure with the same [IssueDraft.id].
  Future<void> report(
    IssueDraft draft, {
    PickedPhoto? photo,
    required void Function(double progress) onProgress,
  });

  Future<void> setFixed(FlatIssue issue, bool fixed);

  /// Removes the breakdown and then its photo.
  Future<void> delete(FlatIssue issue);

  /// A signed URL valid for one hour. Storage refuses it to anyone who is
  /// not a member of the flat.
  Future<Uri> photoUrl(String path);
}
