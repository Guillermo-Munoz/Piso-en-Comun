import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flat_labels.dart';
import 'package:piso_en_comun/features/flats/presentation/flat_validators.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';
import 'package:piso_en_comun/features/flats/presentation/my_flats_screen.dart';
import 'package:piso_en_comun/features/invitations/presentation/invitations_providers.dart';
import 'package:piso_en_comun/l10n/l10n.dart';

import '../../auth/fake_auth_repository.dart';
import '../../invitations/fake_invitations_repository.dart';
import '../fake_flats_repository.dart';

const _paula = SignedIn(AppUser(id: 'paula', email: 'paula@test.local'));

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  testWidgets('Mis pisos is shown in English when English is chosen', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository(_paula)),
          flatsRepositoryProvider.overrideWithValue(
            FakeFlatsRepository(
              myFlat: MyFlat(flat: testFlat(), role: FlatRole.owner),
            ),
          ),
          invitationsRepositoryProvider.overrideWithValue(
            FakeInvitationsRepository(),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: MyFlatsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My flats'), findsOneWidget);
    expect(find.text('New flat'), findsOneWidget);
    expect(find.text('Owner'), findsOneWidget);
    expect(find.byTooltip('Join with a code'), findsOneWidget);
    // The language lives in the profile, not in the app bar.
    expect(find.byTooltip('Language'), findsNothing);
  });

  group('with English chosen', () {
    setUp(() => Intl.defaultLocale = 'en');
    tearDown(() => Intl.defaultLocale = null);

    test('role labels and flat validation messages are in English', () {
      expect(roleLabel(FlatRole.owner), 'Owner');
      expect(roleLabel(FlatRole.reader), 'Reader');
      expect(validateFlatTitle(''), 'Enter the name of the flat or period.');
      expect(validateEndDate(null, null), 'Choose the end date.');
    });
  });
}
