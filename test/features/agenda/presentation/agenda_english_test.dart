import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:piso_en_comun/features/agenda/domain/activity.dart';
import 'package:piso_en_comun/features/agenda/presentation/activity_validators.dart';
import 'package:piso_en_comun/features/agenda/presentation/agenda_labels.dart';
import 'package:piso_en_comun/features/agenda/presentation/agenda_providers.dart';
import 'package:piso_en_comun/features/agenda/presentation/agenda_screen.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';
import 'package:piso_en_comun/l10n/l10n.dart';

import '../../auth/fake_auth_repository.dart';
import '../../flats/fake_flats_repository.dart';
import '../fake_agenda_repository.dart';

const _paula = SignedIn(AppUser(id: 'paula', email: 'paula@test.local'));

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));
  setUp(() => Intl.defaultLocale = 'en');
  tearDown(() => Intl.defaultLocale = null);

  testWidgets('the agenda is shown in English', (tester) async {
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
          agendaRepositoryProvider.overrideWithValue(
            FakeAgendaRepository([
              Activity(
                id: 'a1',
                flatId: 'flat-1',
                createdBy: 'ana',
                title: 'Plumber visit',
                date: DateTime(2026, 10, 6),
                startTime: const LocalTime(17, 0),
                endTime: const LocalTime(18, 0),
                category: ActivityCategory.technician,
              ),
            ]),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: AgendaScreen(flatId: 'flat-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('New activity'), findsOneWidget);
    expect(find.byTooltip('Pick a day'), findsOneWidget);
    expect(find.text('Cleaning'), findsOneWidget);
    expect(find.text('Technician'), findsOneWidget);
    expect(find.text('Tuesday, Oct 6, 2026'), findsOneWidget);
    expect(find.text('17:00 – 18:00'), findsOneWidget);

    await tester.tap(find.text('Cleaning'));
    await tester.pumpAndSettle();

    expect(find.text('No activities in cleaning shifts.'), findsOneWidget);
  });

  test('agenda labels and validation messages are in English', () {
    final now = DateTime(2026, 10, 6, 9);
    expect(relativeDayLabel(DateTime(2026, 10, 6), now), 'Today');
    expect(relativeDayLabel(DateTime(2026, 10, 7), now), 'Tomorrow');
    expect(relativeDayLabel(DateTime(2026, 10, 9), now), 'Friday, Oct 9, 2026');
    expect(categoryShortLabel(ActivityCategory.shopping), 'Shopping');
    expect(categoryLabel(ActivityCategory.meeting), 'Meetings');
    expect(validateActivityTitle(' '), 'Enter a title.');
    expect(
      validateActivityDate(
        DateTime(2027, 7, 1),
        DateTime(2026, 9, 1),
        DateTime(2027, 6, 30),
      ),
      'The day must be between Sep 1, 2026 and Jun 30, 2027.',
    );
    expect(
      validateEndTime(const LocalTime(18, 0), const LocalTime(17, 0)),
      'The end time must be after the start time.',
    );
  });

  test('Spanish stays the default for agenda labels', () {
    Intl.defaultLocale = null;
    final now = DateTime(2026, 10, 6, 9);
    expect(relativeDayLabel(DateTime(2026, 10, 7), now), 'Mañana');
    expect(categoryShortLabel(ActivityCategory.shopping), 'Compras');
  });
}
