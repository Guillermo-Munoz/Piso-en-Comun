import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/app_exceptions.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/photos/photo_picker.dart';
import '../../../core/storage/signed_upload.dart';
import '../domain/flat.dart';
import '../domain/flats_repository.dart';

const flatCoversBucket = 'flat-covers';

class SupabaseFlatsRepository implements FlatsRepository {
  /// [newId] names each uploaded cover file; tests pass a fixed one.
  SupabaseFlatsRepository(
    this._client, {
    http.Client? httpClient,
    String Function()? newId,
  }) : _http = httpClient ?? http.Client(),
       _newId = newId ?? (() => const Uuid().v4());

  final SupabaseClient _client;
  final http.Client _http;
  final String Function() _newId;

  StorageFileApi get _covers => _client.storage.from(flatCoversBucket);

  static const _flatColumns =
      'id, title, address, start_date, end_date, description, archived_at, '
      'cover_path';

  @override
  Future<List<MyFlat>> fetchMyFlats(String userId) async {
    final rows = await _client
        .from('flat_members')
        .select('role, flats($_flatColumns)')
        .eq('user_id', userId);
    return [for (final row in rows) _myFlatFromRow(row)];
  }

  @override
  Future<MyFlat> fetchFlat({
    required String flatId,
    required String userId,
  }) async {
    final row = await _client
        .from('flat_members')
        .select('role, flats($_flatColumns)')
        .eq('flat_id', flatId)
        .eq('user_id', userId)
        .maybeSingle();
    // No row: the flat does not exist or the user is not a member.
    if (row == null) throw const NotFoundException();
    return _myFlatFromRow(row);
  }

  static FlatMember _memberFromRow(Map<String, dynamic> row) {
    final profile = row['profiles'] as Map<String, dynamic>;
    return FlatMember(
      userId: row['user_id'] as String,
      displayName: profile['display_name'] as String,
      role: FlatRole.parse(row['role'] as String),
      joinedAt: DateTime.parse(row['joined_at'] as String).toLocal(),
      isDeleted: profile['deleted_at'] != null,
      avatarPath: profile['avatar_path'] as String?,
    );
  }

  @override
  Future<List<FlatMember>> fetchMembers(String flatId) async {
    final rows = await _client
        .from('flat_members')
        .select(
          'user_id, role, joined_at, '
          'profiles(display_name, deleted_at, avatar_path)',
        )
        .eq('flat_id', flatId)
        .order('joined_at');
    return rows.map(_memberFromRow).toList();
  }

  @override
  Future<Flat> createFlat(FlatDraft draft) async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'create_flat',
      params: {
        'p_id': draft.id,
        'p_title': draft.title,
        'p_address': draft.address,
        'p_start_date': toDbDate(draft.startDate),
        'p_end_date': toDbDate(draft.endDate),
        'p_description': draft.description,
      },
    );
    return _flatFromRow(row);
  }

  @override
  Future<Flat> updateFlat(FlatDraft draft) async {
    // `.single()` throws if RLS filtered the row out (not the owner, or the
    // flat was archived meanwhile), so a rejected edit is never "saved".
    final row = await _client
        .from('flats')
        .update({
          'title': draft.title.trim(),
          'address': draft.address.trim(),
          'start_date': toDbDate(draft.startDate),
          'end_date': toDbDate(draft.endDate),
          'description': _blankToNull(draft.description),
        })
        .eq('id', draft.id)
        .select(_flatColumns)
        .single();
    return _flatFromRow(row);
  }

  @override
  Future<Flat> setArchived({
    required String flatId,
    required bool archived,
  }) async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'set_flat_archived',
      params: {'p_flat_id': flatId, 'p_archived': archived},
    );
    return _flatFromRow(row);
  }

  @override
  Future<String> setCover(
    String flatId,
    PickedPhoto photo, {
    required void Function(double progress) onProgress,
  }) async {
    // Always a new file: a cover is never overwritten, so members still
    // showing the old one keep a working URL until they reload.
    final path = '$flatId/${_newId()}';
    // Creating the signed URL checks the upload policy (owner, active
    // flat); the bucket checks type and size.
    final signed = await _covers.createSignedUploadUrl(path);
    await putWithProgress(
      _http,
      Uri.parse(signed.signedUrl),
      photo.bytes,
      photo.mimeType,
      onProgress,
    );
    onProgress(1);
    final String? previous;
    try {
      previous = await _client.rpc<String?>(
        'set_flat_cover',
        params: {'p_flat_id': flatId, 'p_path': path},
      );
    } catch (_) {
      // The new file is not the cover: do not leave it behind.
      await _removeQuietly(path);
      rethrow;
    }
    if (previous != null) await _removeQuietly(previous);
    return path;
  }

  @override
  Future<void> removeCover(String flatId) async {
    // The cover goes first, so the flat stops showing it even if removing
    // the file then fails.
    final previous = await _client.rpc<String?>(
      'set_flat_cover',
      params: {'p_flat_id': flatId, 'p_path': null},
    );
    if (previous != null) await _removeQuietly(previous);
  }

  @override
  Future<Uri> coverUrl(String coverPath) async =>
      Uri.parse(await _covers.createSignedUrl(coverPath, 3600));

  Future<void> _removeQuietly(String path) async {
    try {
      await _covers.remove([path]);
    } on StorageException {
      // Left in the private bucket, unreachable from the app.
    }
  }

  MyFlat _myFlatFromRow(Map<String, dynamic> row) => MyFlat(
    flat: _flatFromRow(row['flats'] as Map<String, dynamic>),
    role: FlatRole.parse(row['role'] as String),
  );

  Flat _flatFromRow(Map<String, dynamic> row) => Flat(
    id: row['id'] as String,
    title: row['title'] as String,
    address: row['address'] as String,
    startDate: parseDbDate(row['start_date'] as String),
    endDate: parseDbDate(row['end_date'] as String),
    description: row['description'] as String?,
    archivedAt: switch (row['archived_at']) {
      final String value => DateTime.parse(value).toLocal(),
      _ => null,
    },
    coverPath: row['cover_path'] as String?,
  );

  String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
