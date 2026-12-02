import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:piso_en_comun/app/router.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';

import '../features/auth/fake_auth_repository.dart';

void main() {
  // go_router does not detect this MaterialApp: a route declared with
  // `builder:` gets a page with no transition, so screens cut instead of
  // animating and the cover photo cannot fly. Every route must use
  // `pageBuilder:` with a MaterialPage.
  test('every route builds a MaterialPage with a transition', () {
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(routerProvider);

    final withoutPage = <String>[];
    var count = 0;
    void visit(List<RouteBase> routes) {
      for (final route in routes) {
        if (route is GoRoute) {
          count++;
          if (route.pageBuilder == null || route.builder != null) {
            withoutPage.add(route.path);
          }
        }
        visit(route.routes);
      }
    }

    visit(router.configuration.routes);

    expect(count, greaterThan(20));
    expect(withoutPage, isEmpty);
  });
}
