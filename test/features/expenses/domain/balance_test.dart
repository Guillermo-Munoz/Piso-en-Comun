import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/expenses/domain/balance.dart';
import 'package:piso_en_comun/features/expenses/domain/split.dart';

void main() {
  const members = ['paula', 'ana', 'marcos'];

  // Reference example from the brief: a 90 € bill between three and a
  // 24 € purchase shared only by Paula and Ana, both paid by Paula.
  final referenceExpenses = [
    ExpenseRecord(
      paidBy: 'paula',
      amountCents: 9000,
      shares: splitEqually(totalCents: 9000, participantIds: members),
    ),
    ExpenseRecord(
      paidBy: 'paula',
      amountCents: 2400,
      shares: splitEqually(totalCents: 2400, participantIds: ['paula', 'ana']),
    ),
  ];

  test('reference example: total 114,00 € and balances +72 / −42 / −30', () {
    final summary = computeBalances(
      memberIds: members,
      expenses: referenceExpenses,
    );

    expect(summary.totalCents, 11400);
    expect(summary.members.map((m) => m.memberId), members);
    expect(summary.members.map((m) => m.paidCents), [11400, 0, 0]);
    expect(summary.members.map((m) => m.assignedCents), [4200, 4200, 3000]);
    expect(summary.members.map((m) => m.balanceCents), [7200, -4200, -3000]);
  });

  test(
    'positive balance means "must receive", negative "must pay", zero settled',
    () {
      final summary = computeBalances(
        memberIds: [...members, 'lucia'],
        expenses: referenceExpenses,
      );

      expect(summary.members.map((m) => m.status), [
        BalanceStatus.mustReceive,
        BalanceStatus.mustPay,
        BalanceStatus.mustPay,
        BalanceStatus.settled,
      ]);
    },
  );

  test('a member with no expenses appears with zeros', () {
    final summary = computeBalances(memberIds: members, expenses: const []);

    expect(summary.totalCents, 0);
    for (final member in summary.members) {
      expect(member.paidCents, 0);
      expect(member.assignedCents, 0);
      expect(member.balanceCents, 0);
    }
  });

  test('a payer outside the split only accumulates what they paid', () {
    final summary = computeBalances(
      memberIds: members,
      expenses: [
        ExpenseRecord(
          paidBy: 'marcos',
          amountCents: 1000,
          shares: splitEqually(
            totalCents: 1000,
            participantIds: ['paula', 'ana'],
          ),
        ),
      ],
    );

    expect(summary.members.last.paidCents, 1000);
    expect(summary.members.last.assignedCents, 0);
    expect(summary.members.last.balanceCents, 1000);
  });

  test('balances always add up to exactly zero', () {
    final expenses = [
      for (var i = 1; i <= 20; i++)
        ExpenseRecord(
          paidBy: members[i % 3],
          amountCents: i * 337,
          shares: splitEqually(
            totalCents: i * 337,
            participantIds: members.sublist(0, 1 + i % 3),
          ),
        ),
    ];

    final summary = computeBalances(memberIds: members, expenses: expenses);
    final sum = summary.members.fold<int>(0, (acc, m) => acc + m.balanceCents);

    expect(sum, 0);
  });

  test('rejects expenses that reference someone outside the flat', () {
    expect(
      () => computeBalances(
        memberIds: members,
        expenses: [
          ExpenseRecord(
            paidBy: 'stranger',
            amountCents: 100,
            shares: const [SplitShare('paula', 100)],
          ),
        ],
      ),
      throwsArgumentError,
    );
  });

  test('rejects an expense whose shares do not add up to its amount', () {
    expect(
      () => computeBalances(
        memberIds: members,
        expenses: [
          ExpenseRecord(
            paidBy: 'paula',
            amountCents: 2000,
            shares: const [SplitShare('paula', 1999)],
          ),
        ],
      ),
      throwsArgumentError,
    );
  });
}
