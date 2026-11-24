/// Flat balance: who paid what, what each member owes and their balance.
/// Pure Dart, so the summary screen and the tests share the same rules.
library;

import 'split.dart';

/// The data of one expense needed to compute balances.
class ExpenseRecord {
  const ExpenseRecord({
    required this.paidBy,
    required this.amountCents,
    required this.shares,
  });

  final String paidBy;
  final int amountCents;
  final List<SplitShare> shares;
}

enum BalanceStatus { mustReceive, mustPay, settled }

class MemberBalance {
  const MemberBalance({
    required this.memberId,
    required this.paidCents,
    required this.assignedCents,
  });

  final String memberId;
  final int paidCents;
  final int assignedCents;

  /// Paid minus assigned: positive means the member must receive money,
  /// negative means they must pay.
  int get balanceCents => paidCents - assignedCents;

  BalanceStatus get status => switch (balanceCents) {
    > 0 => BalanceStatus.mustReceive,
    < 0 => BalanceStatus.mustPay,
    _ => BalanceStatus.settled,
  };
}

class BalanceSummary {
  const BalanceSummary({required this.totalCents, required this.members});

  final int totalCents;

  /// One entry per member, in the order of the member list given.
  final List<MemberBalance> members;
}

/// Computes the balance of every member of a flat.
///
/// Throws [ArgumentError] when an expense mentions someone outside
/// [memberIds] or its shares do not add up to its amount: either would make
/// the balances stop adding up to zero.
BalanceSummary computeBalances({
  required List<String> memberIds,
  required List<ExpenseRecord> expenses,
}) {
  final paid = {for (final id in memberIds) id: 0};
  final assigned = {for (final id in memberIds) id: 0};
  var total = 0;

  for (final expense in expenses) {
    if (!paid.containsKey(expense.paidBy)) {
      throw ArgumentError.value(expense.paidBy, 'paidBy', 'not a flat member');
    }
    if (remainingCents(
          totalCents: expense.amountCents,
          shares: expense.shares,
        ) !=
        0) {
      throw ArgumentError.value(
        expense.amountCents,
        'amountCents',
        'shares do not add up to the expense amount',
      );
    }

    paid[expense.paidBy] = paid[expense.paidBy]! + expense.amountCents;
    total += expense.amountCents;
    for (final share in expense.shares) {
      if (!assigned.containsKey(share.memberId)) {
        throw ArgumentError.value(
          share.memberId,
          'memberId',
          'not a flat member',
        );
      }
      assigned[share.memberId] = assigned[share.memberId]! + share.amountCents;
    }
  }

  return BalanceSummary(
    totalCents: total,
    members: [
      for (final id in memberIds)
        MemberBalance(
          memberId: id,
          paidCents: paid[id]!,
          assignedCents: assigned[id]!,
        ),
    ],
  );
}
