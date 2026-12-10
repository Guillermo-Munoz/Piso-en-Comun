import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/documents/domain/document.dart';
import 'package:piso_en_comun/features/documents/presentation/document_labels.dart';
import 'package:piso_en_comun/features/documents/presentation/documents_providers.dart';
import 'package:piso_en_comun/features/documents/presentation/documents_screen.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';
import 'package:piso_en_comun/l10n/l10n.dart';

import '../../auth/fake_auth_repository.dart';
import '../../flats/fake_flats_repository.dart';
import '../fakes.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));
  setUp(() => Intl.defaultLocale = 'en');
  tearDown(() => Intl.defaultLocale = null);

  testWidgets('the documents list is shown in English', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          authRepositoryProvider.overrideWithValue(
            FakeAuthRepository(
              const SignedIn(AppUser(id: 'paula', email: 'paula@test.local')),
            ),
          ),
          flatsRepositoryProvider.overrideWithValue(
            FakeFlatsRepository(
              myFlat: MyFlat(flat: testFlat(), role: FlatRole.owner),
              members: [
                FlatMember(
                  userId: 'paula',
                  displayName: 'Paula',
                  role: FlatRole.owner,
                  joinedAt: DateTime(2026, 9, 1),
                ),
              ],
            ),
          ),
          documentsRepositoryProvider.overrideWithValue(
            FakeDocumentsRepository([
              FlatDocument(
                id: 'd1',
                flatId: 'flat-1',
                createdBy: 'paula',
                title: 'Lease',
                storagePath: 'flat-1/d1',
                mimeType: 'application/pdf',
                sizeBytes: 52000,
                createdAt: DateTime(2026, 9, 1),
              ),
            ]),
          ),
          urlOpenerProvider.overrideWithValue(FakeUrlOpener()),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: DocumentsScreen(flatId: 'flat-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Documents'), findsOneWidget);
    expect(find.text('Upload document'), findsOneWidget);
    expect(find.text('Paula · Sep 1, 2026 · 50.8 KB'), findsOneWidget);
    expect(find.byTooltip('Delete Lease'), findsOneWidget);
  });

  test('document sizes and validation messages are in English', () {
    expect(formatFileSize(3 * 1024 * 1024), '3.0 MB');
    expect(validateDocumentTitle('  '), 'Enter a title.');
    expect(
      documentProblemMessage(DocumentFileProblem.empty),
      'The file is empty.',
    );
  });
}
