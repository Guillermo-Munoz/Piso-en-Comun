import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/photos/photo_picker.dart';
import '../../../core/storage/signed_upload.dart';
import '../domain/issue.dart';
import '../domain/issues_repository.dart';

const issuePhotosBucket = 'flat-issue-photos';

/// Signed photo URLs last one hour.
const issuePhotoUrlLifetime = Duration(hours: 1);

class SupabaseIssuesRepository implements IssuesRepository {
  SupabaseIssuesRepository(this._client, {http.Client? httpClient})
    : _http = httpClient ?? http.Client();

  final SupabaseClient _client;
  final http.Client _http;

  StorageFileApi get _bucket => _client.storage.from(issuePhotosBucket);

  @override
  Future<List<FlatIssue>> fetchIssues(String flatId) async {
    final rows = await _client
        .from('flat_issues')
        .select(
          'id, flat_id, created_by, title, description, photo_path, status, '
          'fixed_at, fixed_by, created_at',
        )
        .eq('flat_id', flatId)
        .order('created_at', ascending: false);
    return sortIssues([
      for (final row in rows)
        FlatIssue(
          id: row['id'] as String,
          flatId: row['flat_id'] as String,
          createdBy: row['created_by'] as String,
          title: row['title'] as String,
          description: row['description'] as String?,
          photoPath: row['photo_path'] as String?,
          status: IssueStatus.parse(row['status'] as String),
          fixedAt: switch (row['fixed_at']) {
            final String value => DateTime.parse(value).toLocal(),
            _ => null,
          },
          fixedBy: row['fixed_by'] as String?,
          createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
        ),
    ]);
  }

  @override
  Future<void> report(
    IssueDraft draft, {
    PickedPhoto? photo,
    required void Function(double progress) onProgress,
  }) async {
    if (photo != null) {
      final path = issuePhotoPath(draft.flatId, draft.id);
      // A retry after a failed report finds the photo already there.
      if (!await _bucket.exists(path)) {
        // Creating the signed URL checks the upload policy (owner or editor
        // of an active flat); the bucket checks type and size.
        final signed = await _bucket.createSignedUploadUrl(path);
        await putWithProgress(
          _http,
          Uri.parse(signed.signedUrl),
          photo.bytes,
          photo.mimeType,
          onProgress,
        );
      }
    }
    onProgress(1);
    final description = draft.description?.trim() ?? '';
    await _client.rpc(
      'report_issue',
      params: {
        'p_id': draft.id,
        'p_flat_id': draft.flatId,
        'p_title': draft.title.trim(),
        'p_description': description.isEmpty ? null : description,
        'p_has_photo': photo != null,
      },
    );
  }

  @override
  Future<void> setFixed(FlatIssue issue, bool fixed) => _client.rpc(
    'set_issue_status',
    params: {'p_id': issue.id, 'p_fixed': fixed},
  );

  @override
  Future<void> delete(FlatIssue issue) async {
    // The breakdown goes first, so it disappears even if removing the
    // photo fails; an orphan photo is invisible to everyone.
    final photoPath = await _client.rpc(
      'delete_issue',
      params: {'p_id': issue.id},
    ) as String?;
    if (photoPath == null) return;
    try {
      await _bucket.remove([photoPath]);
    } on StorageException {
      // Left in the private bucket, unreachable from the app.
    }
  }

  @override
  Future<Uri> photoUrl(String path) async => Uri.parse(
    await _bucket.createSignedUrl(path, issuePhotoUrlLifetime.inSeconds),
  );
}
