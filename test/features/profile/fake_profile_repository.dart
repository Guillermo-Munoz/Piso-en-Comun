import 'package:piso_en_comun/features/profile/domain/profile.dart';
import 'package:piso_en_comun/features/profile/domain/profile_repository.dart';

class FakeProfileRepository implements ProfileRepository {
  final profiles = {
    'paula': const Profile(id: 'paula', displayName: 'Paula'),
    'ana': const Profile(id: 'ana', displayName: 'Ana'),
  };

  @override
  Future<Profile> fetch(String userId) async => profiles[userId]!;

  @override
  Future<Profile> updateDisplayName(String userId, String displayName) async =>
      profiles[userId] = Profile(id: userId, displayName: displayName);
}
