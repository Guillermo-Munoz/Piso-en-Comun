import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/issues/domain/issue.dart';
import 'package:piso_en_comun/features/issues/presentation/issues_providers.dart';

import '../../auth/fake_auth_repository.dart';
import '../fakes.dart';

ProviderContainer _container(FakeIssuesRepository repo) {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      authRepositoryProvider.overrideWithValue(
        FakeAuthRepository(
          const SignedIn(AppUser(id: 'ana', email: 'ana@test.local')),
        ),
      ),
      issuesRepositoryProvider.overrideWithValue(repo),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('the flat home counts only pending breakdowns', () async {
    final container = _container(
      FakeIssuesRepository([
        testIssue(id: 'a'),
        testIssue(id: 'b'),
        testIssue(id: 'c', status: IssueStatus.fixed),
      ]),
    );
    final subscription = container.listen(
      pendingIssuesCountProvider('flat-1'),
      (_, _) {},
    );

    expect(subscription.read(), isNull);
    await container.read(issuesProvider('flat-1').future);
    expect(subscription.read(), 2);
  });

  test('a photo URL is signed once and kept for later rebuilds', () async {
    final repo = FakeIssuesRepository();
    final container = _container(repo);

    final first = await container.read(
      issuePhotoUrlProvider('flat-1/i1').future,
    );
    final second = await container.read(
      issuePhotoUrlProvider('flat-1/i1').future,
    );

    expect(second, first);
    expect(repo.signedPaths, ['flat-1/i1']);
  });
}
