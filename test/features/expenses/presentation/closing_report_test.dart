import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/features/expenses/domain/balance.dart';
import 'package:piso_en_comun/features/expenses/domain/split.dart';
import 'package:piso_en_comun/features/expenses/presentation/closing_report.dart';

import '../../flats/fake_flats_repository.dart';

/// formatCents puts a non-breaking space before the euro sign.
const _eur = ' €';

void main() {
  // The PDF reads its fonts from the asset bundle.
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initializeDateFormatting('es_ES'));

  const members = ['paula', 'ana', 'marcos'];
  const names = {'paula': 'Paula', 'ana': 'Ana', 'marcos': 'Marcos'};

  /// The reference example of the brief, both expenses paid by Paula.
  final reference = computeBalances(
    memberIds: members,
    expenses: [
      ExpenseRecord(
        paidBy: 'paula',
        amountCents: 9000,
        shares: splitEqually(totalCents: 9000, participantIds: members),
      ),
      ExpenseRecord(
        paidBy: 'paula',
        amountCents: 2400,
        shares: splitEqually(
          totalCents: 2400,
          participantIds: const ['paula', 'ana'],
        ),
      ),
    ],
  );

  test('the report carries the summary of the closing screen', () {
    final report = ClosingReport.from(
      flat: testFlat(archived: true),
      summary: reference,
      names: names,
      expenseCount: 2,
    );

    expect(report.title, 'Piso Lavapiés');
    expect(report.period, '1 sept 2026 – 30 jun 2027');
    expect(report.closedOn, 'Cerrado el 1 jul 2027');
    expect(report.total, '114,00$_eur');
    expect(report.expenseCount, '2 gastos registrados');
    expect(
      [for (final row in report.balances) (row.name, row.balance)],
      [
        ('Paula', 'Debe recibir +72,00$_eur'),
        ('Ana', 'Debe aportar −42,00$_eur'),
        ('Marcos', 'Debe aportar −30,00$_eur'),
      ],
    );
    expect(report.balances.first.paid, '114,00$_eur');
    expect(report.balances.first.assigned, '42,00$_eur');
    expect(report.transfers, [
      'Ana paga 42,00$_eur a Paula',
      'Marcos paga 30,00$_eur a Paula',
    ]);
    expect(report.fileName, 'cierre-piso-lavapies.pdf');
  });

  test('a settled flat says nobody owes anything', () {
    final report = ClosingReport.from(
      flat: testFlat(archived: true),
      summary: computeBalances(memberIds: members, expenses: const []),
      names: names,
      expenseCount: 0,
    );

    expect(report.expenseCount, '0 gastos registrados');
    expect(report.transfers, ['Nadie debe nada: el piso está en paz.']);
  });

  test('the file name keeps only plain letters and digits', () {
    expect(
      closingFileName('  Ático Ñandú, 3ºB!  '),
      'cierre-atico-nandu-3-b.pdf',
    );
    expect(closingFileName('***'), 'cierre.pdf');
  });

  test('the PDF is a valid document', () async {
    final report = ClosingReport.from(
      flat: testFlat(archived: true),
      summary: reference,
      names: names,
      expenseCount: 2,
    );

    final bytes = await buildClosingPdf(report);

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1000));
  });
}
