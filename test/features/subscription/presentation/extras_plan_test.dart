import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/subscription/presentation/extras_plan.dart';
import 'package:piso_en_comun/l10n/l10n.dart';

Future<void> _pump(WidgetTester tester, Locale locale) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const Scaffold(body: SingleChildScrollView(child: ExtrasPlan())),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('says what the extras include today and what is coming', (
    tester,
  ) async {
    await _pump(tester, const Locale('es'));

    expect(find.text('Qué incluyen los Extras'), findsOneWidget);
    expect(find.text('Incluido'), findsOneWidget);
    expect(find.text('Cierre del periodo'), findsOneWidget);
    expect(find.text('Próximamente'), findsOneWidget);
    expect(find.text('Escanear tickets'), findsOneWidget);
    expect(find.text('Recordatorios'), findsOneWidget);
    expect(find.text('Liquidar deudas'), findsOneWidget);
    expect(find.text('Un solo pago por piso'), findsOneWidget);
  });

  testWidgets('is in English when English is chosen', (tester) async {
    await _pump(tester, const Locale('en'));

    expect(find.text('What the Extras include'), findsOneWidget);
    expect(find.text('Coming soon'), findsOneWidget);
    expect(find.text('Scan receipts'), findsOneWidget);
  });
}
