/// How an expense is divided among flat members. Pure Dart: no Flutter and
/// no Supabase, so the rules are tested without starting the UI.
library;

/// The part of an expense assigned to one member, in cents.
class SplitShare {
  const SplitShare(this.memberId, this.amountCents);

  final String memberId;
  final int amountCents;

  @override
  bool operator ==(Object other) =>
      other is SplitShare &&
      other.memberId == memberId &&
      other.amountCents == amountCents;

  @override
  int get hashCode => Object.hash(memberId, amountCents);

  @override
  String toString() => 'SplitShare($memberId, $amountCents)';
}

enum SplitError {
  totalNotPositive,
  noParticipants,
  duplicateParticipant,
  negativeShare,
  sumMismatch,
}

class InvalidSplitException implements Exception {
  const InvalidSplitException(this.reason, {this.differenceCents = 0});

  final SplitError reason;

  /// Total minus the sum of the shares: positive when cents are still
  /// unassigned, negative when the shares exceed the total.
  final int differenceCents;

  @override
  String toString() =>
      'InvalidSplitException($reason, differenceCents: $differenceCents)';
}

/// Splits [totalCents] equally among [participantIds].
///
/// Leftover cents go one by one to the participants in the order they were
/// selected, so 10,00 € among three gives 3,34 / 3,33 / 3,33.
List<SplitShare> splitEqually({
  required int totalCents,
  required List<String> participantIds,
}) {
  _checkTotal(totalCents);
  _checkParticipants(participantIds);

  final base = totalCents ~/ participantIds.length;
  final leftover = totalCents % participantIds.length;
  return [
    for (var i = 0; i < participantIds.length; i++)
      SplitShare(participantIds[i], base + (i < leftover ? 1 : 0)),
  ];
}

/// Validates a split typed by the user. It is only valid when the shares add
/// up exactly to [totalCents].
List<SplitShare> buildCustomSplit({
  required int totalCents,
  required List<SplitShare> shares,
}) {
  _checkTotal(totalCents);
  _checkParticipants([for (final share in shares) share.memberId]);
  if (shares.any((share) => share.amountCents < 0)) {
    throw const InvalidSplitException(SplitError.negativeShare);
  }

  final difference = remainingCents(totalCents: totalCents, shares: shares);
  if (difference != 0) {
    throw InvalidSplitException(
      SplitError.sumMismatch,
      differenceCents: difference,
    );
  }
  return List.unmodifiable(shares);
}

/// Cents still to assign: lets the form show "faltan 0,01 €" while typing.
int remainingCents({
  required int totalCents,
  required List<SplitShare> shares,
}) => totalCents - shares.fold<int>(0, (sum, share) => sum + share.amountCents);

void _checkTotal(int totalCents) {
  if (totalCents <= 0) {
    throw const InvalidSplitException(SplitError.totalNotPositive);
  }
}

void _checkParticipants(List<String> participantIds) {
  if (participantIds.isEmpty) {
    throw const InvalidSplitException(SplitError.noParticipants);
  }
  if (participantIds.toSet().length != participantIds.length) {
    throw const InvalidSplitException(SplitError.duplicateParticipant);
  }
}
