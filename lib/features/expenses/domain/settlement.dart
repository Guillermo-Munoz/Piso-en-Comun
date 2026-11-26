/// Settling a flat: who should pay whom so every balance ends at zero.
/// Pure Dart, so the closing screen and the tests share the same rules.
library;

import 'balance.dart';

/// [fromId] pays [amountCents] to [toId].
class Transfer {
  const Transfer({
    required this.fromId,
    required this.toId,
    required this.amountCents,
  });

  final String fromId;
  final String toId;
  final int amountCents;

  @override
  bool operator ==(Object other) =>
      other is Transfer &&
      other.fromId == fromId &&
      other.toId == toId &&
      other.amountCents == amountCents;

  @override
  int get hashCode => Object.hash(fromId, toId, amountCents);

  @override
  String toString() => 'Transfer($fromId → $toId: $amountCents)';
}

/// Proposes the transfers that leave every balance of [summary] at zero.
///
/// The largest debt is matched with the largest credit, repeatedly, so a flat
/// of n members needs at most n − 1 transfers. Equal amounts keep the order
/// of the member list, so the same balances always give the same proposal.
///
/// Throws [ArgumentError] when the balances do not add up to zero: no set of
/// transfers could settle them.
List<Transfer> proposeSettlement(BalanceSummary summary) {
  final sum = summary.members.fold<int>(0, (s, m) => s + m.balanceCents);
  if (sum != 0) {
    throw ArgumentError.value(sum, 'summary', 'balances do not add up to zero');
  }

  List<_Pending> pending(bool Function(int balance) include, int sign) {
    final list = [
      for (final (index, member) in summary.members.indexed)
        if (include(member.balanceCents))
          _Pending(member.memberId, sign * member.balanceCents, index),
    ];
    return list..sort((a, b) {
      final byAmount = b.cents.compareTo(a.cents);
      return byAmount != 0 ? byAmount : a.order.compareTo(b.order);
    });
  }

  final debtors = pending((b) => b < 0, -1);
  final creditors = pending((b) => b > 0, 1);

  final transfers = <Transfer>[];
  var d = 0;
  var c = 0;
  while (d < debtors.length && c < creditors.length) {
    final debtor = debtors[d];
    final creditor = creditors[c];
    final amount = debtor.cents < creditor.cents
        ? debtor.cents
        : creditor.cents;
    transfers.add(
      Transfer(fromId: debtor.id, toId: creditor.id, amountCents: amount),
    );
    debtor.cents -= amount;
    creditor.cents -= amount;
    if (debtor.cents == 0) d++;
    if (creditor.cents == 0) c++;
  }
  return transfers;
}

class _Pending {
  _Pending(this.id, this.cents, this.order);

  final String id;
  int cents;
  final int order;
}
