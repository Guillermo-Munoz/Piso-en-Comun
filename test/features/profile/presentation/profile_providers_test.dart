import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/profile/domain/profile.dart';
import 'package:piso_en_comun/features/profile/domain/profile_repository.dart';
import 'package:piso_en_comun/features/profile/presentation/profile_providers.dart';

import '../../auth/fake_auth_repository.dart';

class _FakeProfileRepository implements ProfileRepository {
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

const _paula = SignedIn(AppUser(id: 'paula', email: 'paula@test.local'));
const _ana = SignedIn(AppUser(id: 'ana', email: 'ana@test.local'));

void main() {
  late FakeAuthRepository auth;
  late ProviderContainer container;

  setUp(() {
    auth = FakeAuthRepository(_paula);
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(_FakeProfileRepository()),
      ],
    );
    addTearDown(container.dispose);
  });

  test('loads the profile of the signed in user', () async {
    expect(
      await container.read(currentProfileProvider.future),
      const Profile(id: 'paula', displayName: 'Paula'),
    );
  });

  test('signing out clears the previous account from the app state', () async {
    container.listen(currentProfileProvider, (_, _) {});
    await container.read(currentProfileProvider.future);

    await container.read(authControllerProvider).signOut();
    await Future<void>.delayed(Duration.zero);

    expect(container.read(currentUserProvider), isNull);
    expect(await container.read(currentProfileProvider.future), isNull);
  });

  test('a different account never sees the previous profile', () async {
    container.listen(currentProfileProvider, (_, _) {});
    await container.read(currentProfileProvider.future);

    auth.emit(_ana);
    await Future<void>.delayed(Duration.zero);

    expect(
      await container.read(currentProfileProvider.future),
      const Profile(id: 'ana', displayName: 'Ana'),
    );
  });
}
