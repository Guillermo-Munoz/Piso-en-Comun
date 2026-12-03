import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/photos/photo_picker.dart';
import '../../../core/storage/signed_upload.dart';
import '../domain/profile.dart';
import '../domain/profile_repository.dart';

const profilePhotosBucket = 'profile-photos';

class SupabaseProfileRepository implements ProfileRepository {
  /// [newId] names each uploaded photo file; tests pass a fixed one.
  SupabaseProfileRepository(
    this._client, {
    http.Client? httpClient,
    String Function()? newId,
  }) : _http = httpClient ?? http.Client(),
       _newId = newId ?? (() => const Uuid().v4());

  final SupabaseClient _client;
  final http.Client _http;
  final String Function() _newId;

  StorageFileApi get _photos => _client.storage.from(profilePhotosBucket);

  static const _columns = 'id, display_name, avatar_path';

  @override
  Future<Profile> fetch(String userId) async {
    final row = await _client
        .from('profiles')
        .select(_columns)
        .eq('id', userId)
        .single();
    return _fromRow(row);
  }

  @override
  Future<Profile> updateDisplayName(String userId, String displayName) async {
    // `.single()` fails if RLS filtered the row out, so a rejected update
    // never looks like a success.
    final row = await _client
        .from('profiles')
        .update({'display_name': displayName.trim()})
        .eq('id', userId)
        .select(_columns)
        .single();
    return _fromRow(row);
  }

  @override
  Future<String> setPhoto(
    String userId,
    PickedPhoto photo, {
    required void Function(double progress) onProgress,
  }) async {
    // Always a new file: flatmates still showing the old one keep a working
    // URL until they reload.
    final path = '$userId/${_newId()}';
    // Creating the signed URL checks the upload policy (own folder); the
    // bucket checks type and size.
    final signed = await _photos.createSignedUploadUrl(path);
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
        'set_profile_photo',
        params: {'p_path': path},
      );
    } catch (_) {
      // The new file is not the photo: do not leave it behind.
      await _removeQuietly(path);
      rethrow;
    }
    if (previous != null) await _removeQuietly(previous);
    return path;
  }

  @override
  Future<void> removePhoto() async {
    // The photo goes first, so flatmates stop seeing it even if removing
    // the file then fails.
    final previous = await _client.rpc<String?>(
      'set_profile_photo',
      params: {'p_path': null},
    );
    if (previous != null) await _removeQuietly(previous);
  }

  @override
  Future<Uri> photoUrl(String avatarPath) async =>
      Uri.parse(await _photos.createSignedUrl(avatarPath, 3600));

  Future<void> _removeQuietly(String path) async {
    try {
      await _photos.remove([path]);
    } on StorageException {
      // Left in the private bucket, unreachable from the app.
    }
  }

  Profile _fromRow(Map<String, dynamic> row) => Profile(
    id: row['id'] as String,
    displayName: row['display_name'] as String,
    avatarPath: row['avatar_path'] as String?,
  );
}
