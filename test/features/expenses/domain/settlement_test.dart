import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/expenses/domain/balance.dart';
import 'package:piso_en_comun/features/expenses/domain/settlement.dart';
import 'package:piso_en_comun/features/expenses/domain/split.dart';

BalanceSummary _summary(Map<String, int> balances) => BalanceSummary(
  totalCents: 0,
  members: [
    for (final MapEntry(:key, :value) in balances.entries)
      MemberBalance(
        memberId: key,
        paidCents: value > 0 ? value : 0,
        assignedCents: value < 0 ? -value : 0,
      ),
  ],
);

/// Applies [transfers] to [summary] and returns the balances left.
Map<String, int> _after(BalanceSummary summary, List<Transfer> transfers) {
  final left = {for (final m in summary.members) m.memberId: m.balanceCents};
  for (final t in transfers) {
    left[t.fromId] = left[t.fromId]! + t.amountCents;
    left[t.toId] = left[t.toId]! - t.amountCents;
  }
  return left;
}

void main() {
  test('reference example: Ana pays 42,00 € and Marcos 30,00 € to Paula', () {
    const members = ['paula', 'ana', 'marcos'];
    final summary = computeBalances(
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
            participantIds: ['paula', 'ana'],
          ),
        ),
      ],
    );

    expect(proposeSettlement(summary), const [
      Transfer(fromId: 'ana', toId: 'paula', amountCents: 4200),
      Transfer(fromId: 'marcos', toId: 'paula', amountCents: 3000),
    ]);
  });

  test('everyone settled: no transfers', () {
    expect(proposeSettlement(_summary({'a': 0, 'b': 0})), isEmpty);
  });

  test('one debtor pays several creditors, largest creditor first', () {
    final summary = _summary({'a': 1000, 'b': 2500, 'c': -3500});

    expect(proposeSettlement(summary), const [
      Transfer(fromId: 'c', toId: 'b', amountCents: 2500),
      Transfer(fromId: 'c', toId: 'a', amountCents: 1000),
    ]);
  });

  test('ties keep the member order, so the proposal is always the same', () {
    final summary = _summary({'a': -500, 'b': 500, 'c': -500, 'd': 500});

    expect(proposeSettlement(summary), const [
      Transfer(fromId: 'a', toId: 'b', amountCents: 500),
      Transfer(fromId: 'c', toId: 'd', amountCents: 500),
    ]);
  });

  test('the transfers leave every balance at zero, to the cent', () {
    // 10,00 € among three: 3,34 / 3,33 / 3,33, paid by different people.
    const members = ['a', 'b', 'c', 'd'];
    final summary = computeBalances(
      memberIds: members,
      expenses: [
        ExpenseRecord(
          paidBy: 'a',
          amountCents: 1000,
          shares: splitEqually(
            totalCents: 1000,
            participantIds: ['a', 'b', 'c'],
          ),
        ),
        ExpenseRecord(
          paidBy: 'b',
          amountCents: 4999,
          shares: splitEqually(totalCents: 4999, participantIds: members),
        ),
        ExpenseRecord(
          paidBy: 'd',
          amountCents: 701,
          shares: splitEqually(totalCents: 701, participantIds: ['c', 'd']),
        ),
      ],
    );

    final transfers = proposeSettlement(summary);

    expect(_after(summary, transfers).values, everyElement(0));
    expect(transfers.length, lessThan(members.length));
    expect(transfers.every((t) => t.amountCents > 0), isTrue);
  });

  test('balances that do not add up to zero are rejected', () {
    expect(
      () => proposeSettlement(_summary({'a': 100, 'b': -99})),
      throwsArgumentError,
    );
  });
}
