import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';

import '../../auth/fake_auth_repository.dart';
import '../fake_flats_repository.dart';

/// Signs a different URL each time, so a renewal is observable.
class _SigningFlatsRepository extends FakeFlatsRepository {
  _SigningFlatsRepository()
    : super(
        myFlat: MyFlat(flat: testFlat(), role: FlatRole.owner),
      );

  int signed = 0;

  @override
  Future<Uri> coverUrl(String coverPath) async =>
      Uri.parse('https://storage.test/$coverPath?token=${++signed}');
}

void main() {
  testWidgets('a cover URL still in use is signed again before it expires', (
    tester,
  ) async {
    final repo = _SigningFlatsRepository();
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(
          FakeAuthRepository(
            const SignedIn(AppUser(id: 'paula', email: 'paula@test.local')),
          ),
        ),
        flatsRepositoryProvider.overrideWithValue(repo),
      ],
    );
    final provider = flatCoverUrlProvider('flat-1/cover-1');
    final subscription = container.listen(provider, (_, _) {});

    await tester.pump();
    expect(subscription.read().value?.queryParameters['token'], '1');

    // Signed URLs last an hour.
    await tester.pump(const Duration(minutes: 51));
    await tester.pump();

    expect(subscription.read().value?.queryParameters['token'], '2');

    // Disposing cancels the next renewal before the timer check.
    subscription.close();
    container.dispose();
  });
}
