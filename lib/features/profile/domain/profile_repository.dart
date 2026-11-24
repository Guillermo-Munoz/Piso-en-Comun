import 'profile.dart';

abstract interface class ProfileRepository {
  Future<Profile> fetch(String userId);

  Future<Profile> updateDisplayName(String userId, String displayName);
}
