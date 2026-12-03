import 'package:piso_en_comun/core/photos/photo_picker.dart';
import 'package:piso_en_comun/features/profile/domain/profile.dart';
import 'package:piso_en_comun/features/profile/domain/profile_repository.dart';

class FakeProfileRepository implements ProfileRepository {
  final profiles = {
    'paula': const Profile(id: 'paula', displayName: 'Paula'),
    'ana': const Profile(id: 'ana', displayName: 'Ana'),
  };

  /// Photos uploaded, in order.
  final uploaded = <PickedPhoto>[];
  int removePhotoCalls = 0;

  /// Thrown by the next [setPhoto], if set.
  Object? setPhotoError;
  int _nextPhoto = 0;

  @override
  Future<Profile> fetch(String userId) async => profiles[userId]!;

  @override
  Future<Profile> updateDisplayName(String userId, String displayName) async =>
      profiles[userId] = Profile(
        id: userId,
        displayName: displayName,
        avatarPath: profiles[userId]?.avatarPath,
      );

  @override
  Future<String> setPhoto(
    String userId,
    PickedPhoto photo, {
    required void Function(double progress) onProgress,
  }) async {
    onProgress(0.5);
    if (setPhotoError case final error?) {
      setPhotoError = null;
      throw error;
    }
    uploaded.add(photo);
    onProgress(1);
    final path = '$userId/photo-${++_nextPhoto}';
    final current = profiles[userId]!;
    profiles[userId] = Profile(
      id: userId,
      displayName: current.displayName,
      avatarPath: path,
    );
    return path;
  }

  @override
  Future<void> removePhoto() async {
    removePhotoCalls++;
    for (final entry in profiles.entries.toList()) {
      profiles[entry.key] = Profile(
        id: entry.value.id,
        displayName: entry.value.displayName,
      );
    }
  }

  @override
  Future<Uri> photoUrl(String avatarPath) async =>
      Uri.parse('https://storage.test/$avatarPath');
}
