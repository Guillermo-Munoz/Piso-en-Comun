import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';
import 'package:piso_en_comun/features/invitations/domain/invitation.dart';
import 'package:piso_en_comun/features/invitations/presentation/invitation_labels.dart';
import 'package:piso_en_comun/features/invitations/presentation/invitations_providers.dart';
import 'package:piso_en_comun/features/invitations/presentation/invite_screen.dart';
import 'package:piso_en_comun/l10n/l10n.dart';

import '../../auth/fake_auth_repository.dart';
import '../../flats/fake_flats_repository.dart';
import '../fake_invitations_repository.dart';

const _paula = SignedIn(AppUser(id: 'paula', email: 'paula@test.local'));

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  testWidgets('the invite screen is shown in English when English is chosen', (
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
          home: InviteScreen(flatId: 'flat-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Invite to the flat'), findsOneWidget);
    expect(find.text('By email'), findsOneWidget);
    expect(find.text('Reader'), findsOneWidget);
    expect(find.text('Create invitation'), findsOneWidget);
  });

  group('with English chosen', () {
    setUp(() => Intl.defaultLocale = 'en');
    tearDown(() => Intl.defaultLocale = null);

    test('invitation statuses and code errors are in English', () {
      expect(invitationStatusLabel(InvitationStatus.expired), 'Expired');
      expect(validateInvitationCode(''), 'Enter the invitation code.');
    });
  });
}
