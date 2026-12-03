import '../../../core/photos/photo_picker.dart';
import 'profile.dart';

abstract interface class ProfileRepository {
  Future<Profile> fetch(String userId);

  Future<Profile> updateDisplayName(String userId, String displayName);

  /// Uploads [photo] as a new file in [userId]'s folder and makes it the
  /// profile photo, reporting the upload through [onProgress]. The previous
  /// photo's file is removed afterwards. Returns the new path.
  Future<String> setPhoto(
    String userId,
    PickedPhoto photo, {
    required void Function(double progress) onProgress,
  });

  /// Clears the profile photo, then removes its file.
  Future<void> removePhoto();

  /// A short-lived URL to show the photo at [avatarPath].
  Future<Uri> photoUrl(String avatarPath);
}
