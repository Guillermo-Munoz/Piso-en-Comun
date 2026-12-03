import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/documents/domain/document.dart';
import 'package:piso_en_comun/features/documents/presentation/documents_providers.dart';
import 'package:piso_en_comun/features/documents/presentation/documents_screen.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';

import '../../auth/fake_auth_repository.dart';
import '../../flats/fake_flats_repository.dart';
import '../fakes.dart';

/// Fails the next [failures] fetches, like a lost connection.
class _FlakyDocumentsRepository extends FakeDocumentsRepository {
  _FlakyDocumentsRepository(super.documents);

  int failures = 0;

  @override
  Future<List<FlatDocument>> fetchDocuments(String flatId) async {
    if (failures > 0) {
      failures--;
      throw StateError('offline');
    }
    return super.fetchDocuments(flatId);
  }
}

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  testWidgets('documents retry after a connection error and say so', (
    tester,
  ) async {
    final repo = _FlakyDocumentsRepository([
      FlatDocument(
        id: 'd1',
        flatId: 'flat-1',
        createdBy: 'paula',
        title: 'Contrato',
        storagePath: 'flat-1/d1',
        mimeType: 'application/pdf',
        sizeBytes: 52000,
        createdAt: DateTime(2026, 9, 1),
      ),
    ])..failures = 1;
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
            ),
          ),
          documentsRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(home: DocumentsScreen(flatId: 'flat-1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.text('Contrato'), findsNothing);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('Contrato'), findsOneWidget);
    expect(
      find.text('Conexión recuperada: documentos actualizados.'),
      findsOneWidget,
    );
  });
}
