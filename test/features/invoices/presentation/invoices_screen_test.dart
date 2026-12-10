import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/documents/presentation/documents_providers.dart';
import 'package:piso_en_comun/features/invoices/domain/invoice.dart';
import 'package:piso_en_comun/features/invoices/presentation/invoice_providers.dart';
import 'package:piso_en_comun/features/invoices/presentation/invoices_screen.dart';

import '../../auth/fake_auth_repository.dart';
import '../../documents/fakes.dart';
import '../fake_invoice_repository.dart';

Future<FakeUrlOpener> _pump(WidgetTester tester, List<Invoice> invoices) async {
  final opener = FakeUrlOpener();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(
          FakeAuthRepository(
            const SignedIn(AppUser(id: 'paula', email: 'paula@test.local')),
          ),
        ),
        invoiceRepositoryProvider.overrideWithValue(
          FakeInvoiceRepository(invoices),
        ),
        urlOpenerProvider.overrideWithValue(opener),
      ],
      child: const MaterialApp(home: InvoicesScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return opener;
}

void main() {
  testWidgets('lists each invoice with its number, date, amount and state', (
    tester,
  ) async {
    await _pump(tester, [december, november]);

    expect(find.text('Factura PEC-0002'), findsOneWidget);
    expect(find.text('01/12/2026 · 1,00\u00a0€'), findsOneWidget);
    expect(find.text('Pagada'), findsOneWidget);
    expect(find.text('Factura PEC-0001'), findsOneWidget);
    expect(find.text('Pendiente'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Factura PEC-0002')).dy,
      lessThan(tester.getTopLeft(find.text('Factura PEC-0001')).dy),
    );
    expect(find.textContaining('por correo'), findsOneWidget);
  });

  testWidgets('downloading opens the PDF', (tester) async {
    final opener = await _pump(tester, [december]);

    await tester.tap(find.byTooltip('Descargar PDF'));
    await tester.pumpAndSettle();

    expect(opener.opened, [Uri.parse('https://pay.stripe.com/invoice/2/pdf')]);
  });

  testWidgets('tapping an invoice opens its page', (tester) async {
    final opener = await _pump(tester, [december]);

    await tester.tap(find.text('Factura PEC-0002'));
    await tester.pumpAndSettle();

    expect(opener.opened, [Uri.parse('https://invoice.stripe.com/i/2')]);
  });

  testWidgets('an invoice without a PDF yet offers no download', (
    tester,
  ) async {
    await _pump(tester, [november]);

    expect(find.byTooltip('Descargar PDF'), findsNothing);
  });

  testWidgets('without invoices it says when they will appear', (tester) async {
    await _pump(tester, []);

    expect(find.textContaining('Todavía no tienes facturas'), findsOneWidget);
  });
}
