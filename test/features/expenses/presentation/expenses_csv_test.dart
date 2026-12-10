import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:piso_en_comun/features/expenses/domain/balance.dart';
import 'package:piso_en_comun/features/expenses/domain/expense.dart';
import 'package:piso_en_comun/features/expenses/domain/split.dart';
import 'package:piso_en_comun/features/expenses/presentation/expenses_csv.dart';

Expense _expense(
  String id,
  String title,
  int amount,
  List<String> people, {
  String paidBy = 'paula',
  SplitMode mode = SplitMode.equal,
  List<SplitShare>? shares,
  ExpenseCategory category = ExpenseCategory.bills,
  DateTime? date,
}) => Expense(
  id: id,
  flatId: 'flat-1',
  createdBy: 'paula',
  paidBy: paidBy,
  title: title,
  amountCents: amount,
  date: date ?? DateTime(2026, 10, 2),
  category: category,
  splitMode: mode,
  shares: shares ?? splitEqually(totalCents: amount, participantIds: people),
);

const _names = {'paula': 'Paula', 'ana': 'Ana', 'marcos': 'Marcos'};

/// The demo case of the brief: a 90 € bill among the three and a 24 €
/// purchase shared only by Paula and Ana.
final _demo = [
  _expense('e1', 'Factura de la luz', 9000, ['paula', 'ana', 'marcos']),
  _expense(
    'e2',
    'Compra',
    2400,
    ['paula', 'ana'],
    category: ExpenseCategory.groceries,
    date: DateTime(2026, 10, 5),
  ),
];

String _csv() => buildExpensesCsv(
  expenses: _demo,
  namesById: _names,
  summary: computeBalances(
    memberIds: const ['paula', 'ana', 'marcos'],
    expenses: [for (final expense in _demo) expense.toRecord()],
  ),
);

void main() {
  test('lists the expenses with their participants and the balance summary', () {
    final lines = _csv().split('\r\n');

    expect(lines, [
      'Gastos',
      'Fecha;Concepto;Categoría;Importe (€);Pagado por;Reparto;Participantes',
      '2026-10-02;Factura de la luz;Facturas;90,00;Paula;A partes iguales;'
          'Paula: 30,00 | Ana: 30,00 | Marcos: 30,00',
      '2026-10-05;Compra;Compras de supermercado;24,00;Paula;A partes iguales;'
          'Paula: 12,00 | Ana: 12,00',
      '',
      'Resumen de saldos',
      'Miembro;Ha pagado (€);Le corresponde (€);Saldo (€);Estado',
      'Paula;114,00;42,00;72,00;Debe recibir',
      'Ana;0,00;42,00;-42,00;Debe aportar',
      'Marcos;0,00;30,00;-30,00;Debe aportar',
      'Total;114,00;114,00;0,00;',
      '',
    ]);
  });

  test('quotes a field with the separator, quotes or a line break', () {
    final csv = buildExpensesCsv(
      expenses: [
        _expense('e1', 'Pizza; "familiar"', 1000, ['paula']),
      ],
      namesById: _names,
      summary: computeBalances(
        memberIds: const ['paula'],
        expenses: [
          _expense('e1', 'x', 1000, ['paula']).toRecord(),
        ],
      ),
    );

    expect(csv, contains('2026-10-02;"Pizza; ""familiar""";Facturas;10,00;'));
  });

  test('a custom split lists each amount and a member at zero is settled', () {
    final csv = buildExpensesCsv(
      expenses: [
        _expense(
          'e1',
          'Internet',
          3000,
          const [],
          paidBy: 'ana',
          mode: SplitMode.custom,
          shares: const [SplitShare('ana', 1000), SplitShare('paula', 2000)],
        ),
      ],
      namesById: _names,
      summary: computeBalances(
        memberIds: const ['paula', 'ana', 'marcos'],
        expenses: [
          _expense(
            'e1',
            'Internet',
            3000,
            const [],
            paidBy: 'ana',
            shares: const [SplitShare('ana', 1000), SplitShare('paula', 2000)],
          ).toRecord(),
        ],
      ),
    );

    expect(csv, contains(';Ana;Personalizado;Ana: 10,00 | Paula: 20,00'));
    expect(csv, contains('Marcos;0,00;0,00;0,00;Al día'));
  });

  group('in English', () {
    setUp(() => Intl.defaultLocale = 'en');
    tearDown(() => Intl.defaultLocale = null);

    test('uses commas between fields and a point for decimals', () {
      final lines = _csv().split('\r\n');

      expect(lines[0], 'Expenses');
      expect(
        lines[1],
        'Date,Concept,Category,Amount (€),Paid by,Split,Participants',
      );
      expect(
        lines[2],
        '2026-10-02,Factura de la luz,Bills,90.00,Paula,Equally,'
        'Paula: 30.00 | Ana: 30.00 | Marcos: 30.00',
      );
      expect(lines, contains('Ana,0.00,42.00,-42.00,Owes'));
    });
  });

  test('names the file after the flat', () {
    expect(expensesCsvFileName('Piso Malasaña'), 'gastos-piso-malasana.csv');
  });
}
