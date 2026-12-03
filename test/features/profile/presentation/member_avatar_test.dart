import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/core/photos/remote_photo.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/profile/presentation/member_avatar.dart';
import 'package:piso_en_comun/features/profile/presentation/profile_providers.dart';

import '../../auth/fake_auth_repository.dart';
import '../fake_profile_repository.dart';

/// Counts how many URLs were signed.
class _CountingProfileRepository extends FakeProfileRepository {
  int signed = 0;

  @override
  Future<Uri> photoUrl(String avatarPath) async {
    signed++;
    return super.photoUrl(avatarPath);
  }
}

Widget _app(_CountingProfileRepository repo, Widget child) => ProviderScope(
  overrides: [
    authRepositoryProvider.overrideWithValue(
      FakeAuthRepository(
        const SignedIn(AppUser(id: 'ana', email: 'ana@test.local')),
      ),
    ),
    profileRepositoryProvider.overrideWithValue(repo),
  ],
  child: MaterialApp(
    home: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('a member without a photo shows their initial', (tester) async {
    final repo = _CountingProfileRepository();
    await tester.pumpWidget(
      _app(
        repo,
        const MemberAvatar(color: Colors.teal, name: 'Paula', avatarPath: null),
      ),
    );
    await tester.pump();

    expect(find.text('P'), findsOneWidget);
    expect(find.byType(RemotePhoto), findsNothing);
    expect(repo.signed, 0);
  });

  testWidgets('a member with a photo shows it, signed once across rebuilds', (
    tester,
  ) async {
    final repo = _CountingProfileRepository();
    Widget avatar(double size) => MemberAvatar(
      color: Colors.teal,
      name: 'Paula',
      avatarPath: 'paula/photo-1',
      size: size,
    );
    await tester.pumpWidget(_app(repo, avatar(40)));
    await tester.pump();

    final photo = tester.widget<RemotePhoto>(find.byType(RemotePhoto));
    expect(photo.url, Uri.parse('https://storage.test/paula/photo-1'));
    expect(find.text('P'), findsNothing);

    await tester.pumpWidget(_app(repo, avatar(48)));
    await tester.pump();
    expect(repo.signed, 1);

    // Disposing the scope cancels the renewal timer of the signed URL.
    await tester.pumpWidget(const SizedBox());
  });
}
