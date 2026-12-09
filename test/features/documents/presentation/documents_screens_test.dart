import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/core/layout/adaptive_layout.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/documents/domain/document.dart';
import 'package:piso_en_comun/features/documents/presentation/documents_providers.dart';
import 'package:piso_en_comun/features/documents/presentation/documents_screen.dart';
import 'package:piso_en_comun/features/documents/presentation/upload_document_screen.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/fake_auth_repository.dart';
import '../../flats/fake_flats_repository.dart';
import '../fakes.dart';

final _contract = FlatDocument(
  id: 'd1',
  flatId: 'flat-1',
  createdBy: 'paula',
  title: 'Contrato',
  storagePath: 'flat-1/d1',
  mimeType: 'application/pdf',
  sizeBytes: 52000,
  createdAt: DateTime(2026, 9, 1),
);

Future<void> _pump(
  WidgetTester tester, {
  required String location,
  required FakeDocumentsRepository repo,
  FakeDocumentPicker? picker,
  FakeUrlOpener? opener,
  FlatRole role = FlatRole.owner,
}) async {
  final router = GoRouter(
    initialLocation: '/documents',
    routes: [
      GoRoute(
        path: '/documents',
        builder: (_, _) => const DocumentsScreen(flatId: 'flat-1'),
        routes: [
          GoRoute(
            path: 'upload',
            builder: (_, _) => const UploadDocumentScreen(flatId: 'flat-1'),
          ),
        ],
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(
          FakeAuthRepository(
            const SignedIn(AppUser(id: 'paula', email: 'paula@test.local')),
          ),
        ),
        flatsRepositoryProvider.overrideWithValue(
          FakeFlatsRepository(
            myFlat: MyFlat(flat: testFlat(), role: role),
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
        documentsRepositoryProvider.overrideWithValue(repo),
        documentPickerProvider.overrideWithValue(
          picker ?? FakeDocumentPicker(null),
        ),
        urlOpenerProvider.overrideWithValue(opener ?? FakeUrlOpener()),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  if (location != '/documents') router.push(location);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  group('Documentos', () {
    testWidgets('lists documents and opens one through a signed URL', (
      tester,
    ) async {
      final opener = FakeUrlOpener();
      await _pump(
        tester,
        location: '/documents',
        repo: FakeDocumentsRepository([_contract]),
        opener: opener,
      );

      expect(find.text('Contrato'), findsOneWidget);
      expect(find.textContaining('Paula'), findsOneWidget);

      await tester.tap(find.text('Contrato'));
      await tester.pumpAndSettle();

      expect(opener.opened.single.toString(), 'https://example.test/signed/d1');
    });

    testWidgets('on a laptop window the list is a centred column', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(1600, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pump(
        tester,
        location: '/documents',
        repo: FakeDocumentsRepository([_contract]),
        opener: FakeUrlOpener(),
      );

      final side = (1600 - readableContentWidth) / 2;
      final row = find.ancestor(
        of: find.text('Contrato'),
        matching: find.byType(ListTile),
      );
      expect(tester.getTopLeft(row).dx, greaterThanOrEqualTo(side));
      expect(tester.getTopRight(row).dx, lessThanOrEqualTo(1600 - side));
    });

    testWidgets('a file the account cannot access is explained', (
      tester,
    ) async {
      final repo = FakeDocumentsRepository([_contract])
        ..downloadError = const StorageException(
          'Object not found',
          statusCode: '400',
        );
      await _pump(tester, location: '/documents', repo: repo);

      await tester.tap(find.text('Contrato'));
      await tester.pumpAndSettle();

      expect(find.text('No existe o ya no tienes acceso.'), findsOneWidget);
    });

    testWidgets('a reader cannot upload documents', (tester) async {
      await _pump(
        tester,
        location: '/documents',
        repo: FakeDocumentsRepository(),
        role: FlatRole.reader,
      );
      expect(find.text('Subir documento'), findsNothing);
      expect(find.text('Todavía no hay documentos.'), findsOneWidget);
    });
  });

  group('Subir documento', () {
    testWidgets('shows the progress and returns when the upload finishes', (
      tester,
    ) async {
      final repo = FakeDocumentsRepository();
      await _pump(
        tester,
        location: '/documents/upload',
        repo: repo,
        picker: FakeDocumentPicker(pickedFile('Contrato alquiler.pdf', 52000)),
      );

      await tester.tap(find.text('Elegir archivo'));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(TextFormField, 'Contrato alquiler'),
        findsOneWidget,
      );

      await tester.tap(find.text('Subir'));
      await tester.pump();
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.textContaining('%'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(repo.uploadedIds, hasLength(1));
      expect(find.text('Documento subido.'), findsOneWidget);
      expect(find.text('Todavía no hay documentos.'), findsOneWidget);
    });

    testWidgets('a failed upload can be retried with the same document', (
      tester,
    ) async {
      final repo = FakeDocumentsRepository()
        ..uploadErrors.add(
          const StorageException('Network error', statusCode: '503'),
        );
      await _pump(
        tester,
        location: '/documents/upload',
        repo: repo,
        picker: FakeDocumentPicker(pickedFile('foto.png', 2048)),
      );

      await tester.tap(find.text('Elegir archivo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Subir'));
      await tester.pumpAndSettle();

      expect(find.text('Reintentar'), findsOneWidget);
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(repo.uploadedIds, hasLength(2));
      expect(repo.uploadedIds.toSet(), hasLength(1));
      expect(find.text('Todavía no hay documentos.'), findsOneWidget);
    });

    testWidgets('unsupported or oversized files are rejected before upload', (
      tester,
    ) async {
      final picker = FakeDocumentPicker(pickedFile('animacion.gif', 100));
      final repo = FakeDocumentsRepository();
      await _pump(
        tester,
        location: '/documents/upload',
        repo: repo,
        picker: picker,
      );

      await tester.tap(find.text('Elegir archivo'));
      await tester.pumpAndSettle();
      expect(
        find.text('Solo se admiten archivos PDF, JPEG o PNG.'),
        findsOneWidget,
      );

      picker.file = pickedFile('enorme.pdf', maxDocumentBytes + 1);
      await tester.tap(find.text('Elegir otro archivo'));
      await tester.pumpAndSettle();
      expect(find.text('El archivo supera los 10 MB.'), findsOneWidget);

      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Subir'))
            .onPressed,
        isNull,
      );
      expect(repo.uploadedIds, isEmpty);
    });
  });
}
