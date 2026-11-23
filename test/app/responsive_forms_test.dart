import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/auth/presentation/login_screen.dart';
import 'package:piso_en_comun/features/auth/presentation/register_screen.dart';
import 'package:piso_en_comun/features/documents/presentation/documents_providers.dart';
import 'package:piso_en_comun/features/documents/presentation/upload_document_screen.dart';
import 'package:piso_en_comun/features/expenses/presentation/expense_form_screen.dart';
import 'package:piso_en_comun/features/expenses/presentation/expenses_providers.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flat_form_screen.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';

import '../features/auth/fake_auth_repository.dart';
import '../features/documents/fakes.dart';
import '../features/expenses/fake_expenses_repository.dart';
import '../features/flats/fake_flats_repository.dart';

/// Screen sizes from the brief: a small phone and a tablet.
const _sizes = {'small phone': Size(320, 568), 'tablet': Size(1024, 1366)};

/// Height taken by the on-screen keyboard on the small phone.
const _keyboard = 260.0;

final _forms = <String, (Widget, String)>{
  'Iniciar sesión': (const LoginScreen(), 'Entrar'),
  'Crear cuenta': (const RegisterScreen(), 'Crear cuenta'),
  'Nuevo piso': (const FlatFormScreen(), 'Crear piso'),
  'Nuevo gasto': (const ExpenseFormScreen(flatId: 'flat-1'), 'Guardar gasto'),
  'Subir documento': (const UploadDocumentScreen(flatId: 'flat-1'), 'Subir'),
};

Future<void> _pump(WidgetTester tester, Widget screen) {
  return tester.pumpWidget(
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
            myFlat: MyFlat(flat: testFlat(), role: FlatRole.owner),
            members: [
              for (final (id, name) in [
                ('paula', 'Paula'),
                ('ana', 'Ana'),
                ('marcos', 'Marcos'),
              ])
                FlatMember(
                  userId: id,
                  displayName: name,
                  role: FlatRole.editor,
                  joinedAt: DateTime(2026, 9, 1),
                ),
            ],
          ),
        ),
        expensesRepositoryProvider.overrideWithValue(FakeExpensesRepository()),
        documentsRepositoryProvider.overrideWithValue(
          FakeDocumentsRepository(),
        ),
        documentPickerProvider.overrideWithValue(FakeDocumentPicker(null)),
      ],
      child: MaterialApp(home: screen),
    ),
  );
}

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  for (final MapEntry(key: sizeName, value: size) in _sizes.entries) {
    for (final MapEntry(key: formName, value: (screen, submit))
        in _forms.entries) {
      testWidgets('$formName fits a $sizeName with the keyboard open', (
        tester,
      ) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1
          ..viewInsets = FakeViewPadding(
            bottom: sizeName == 'small phone' ? _keyboard : 0,
          );
        addTearDown(tester.view.reset);

        await _pump(tester, screen);
        await tester.pumpAndSettle();

        // No RenderFlex overflow or other layout error.
        expect(tester.takeException(), isNull);

        // The submit button can be scrolled above the keyboard.
        final button = find.widgetWithText(FilledButton, submit);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        final rect = tester.getRect(button);
        expect(
          rect.bottom,
          lessThanOrEqualTo(
            size.height - (sizeName == 'small phone' ? _keyboard : 0),
          ),
        );
      });
    }
  }
}
