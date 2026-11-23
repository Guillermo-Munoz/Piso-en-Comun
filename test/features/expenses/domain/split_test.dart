import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/expenses/domain/split.dart';

Matcher _splitError(SplitError reason) => throwsA(
  isA<InvalidSplitException>().having((e) => e.reason, 'reason', reason),
);

Map<String, int> _asMap(List<SplitShare> shares) => {
  for (final share in shares) share.memberId: share.amountCents,
};

void main() {
  group('splitEqually', () {
    test(
      '10,00 € between three gives 3,34 / 3,33 / 3,33 in selection order',
      () {
        final shares = splitEqually(
          totalCents: 1000,
          participantIds: ['paula', 'ana', 'marcos'],
        );

        expect(shares.map((s) => s.memberId), ['paula', 'ana', 'marcos']);
        expect(shares.map((s) => s.amountCents), [334, 333, 333]);
      },
    );

    test('leftover cents follow the selection order, not the member list', () {
      final shares = splitEqually(
        totalCents: 1000,
        participantIds: ['marcos', 'paula', 'ana'],
      );

      expect(_asMap(shares), {'marcos': 334, 'paula': 333, 'ana': 333});
    });

    test('hands out several leftover cents one by one', () {
      final shares = splitEqually(
        totalCents: 1001,
        participantIds: ['a', 'b', 'c'],
      );

      expect(shares.map((s) => s.amountCents), [334, 334, 333]);
    });

    test('shares always add up exactly to the total', () {
      for (final total in [1, 2, 99, 100, 1000, 9999, 12345]) {
        for (var people = 1; people <= 7; people++) {
          final ids = [for (var i = 0; i < people; i++) 'm$i'];
          final shares = splitEqually(totalCents: total, participantIds: ids);
          final sum = shares.fold<int>(0, (acc, s) => acc + s.amountCents);
          expect(sum, total, reason: '$total between $people');
        }
      }
    });

    test('rejects a non-positive total', () {
      expect(
        () => splitEqually(totalCents: 0, participantIds: ['a']),
        _splitError(SplitError.totalNotPositive),
      );
    });

    test('rejects an empty selection', () {
      expect(
        () => splitEqually(totalCents: 1000, participantIds: []),
        _splitError(SplitError.noParticipants),
      );
    });

    test('rejects selecting the same member twice', () {
      expect(
        () => splitEqually(totalCents: 1000, participantIds: ['a', 'a']),
        _splitError(SplitError.duplicateParticipant),
      );
    });
  });

  group('buildCustomSplit', () {
    test('accepts shares that add up to the total and keeps their order', () {
      final shares = buildCustomSplit(
        totalCents: 2000,
        shares: const [SplitShare('ana', 1500), SplitShare('paula', 500)],
      );

      expect(_asMap(shares), {'ana': 1500, 'paula': 500});
      expect(shares.first.memberId, 'ana');
    });

    test('rejects 20,00 € split as 19,99 € and reports the missing cent', () {
      expect(
        () => buildCustomSplit(
          totalCents: 2000,
          shares: const [SplitShare('ana', 1000), SplitShare('paula', 999)],
        ),
        throwsA(
          isA<InvalidSplitException>()
              .having((e) => e.reason, 'reason', SplitError.sumMismatch)
              .having((e) => e.differenceCents, 'differenceCents', 1),
        ),
      );
    });

    test('rejects shares that exceed the total', () {
      expect(
        () => buildCustomSplit(
          totalCents: 2000,
          shares: const [SplitShare('ana', 2001)],
        ),
        throwsA(
          isA<InvalidSplitException>()
              .having((e) => e.reason, 'reason', SplitError.sumMismatch)
              .having((e) => e.differenceCents, 'differenceCents', -1),
        ),
      );
    });

    test('rejects a negative share', () {
      expect(
        () => buildCustomSplit(
          totalCents: 1000,
          shares: const [SplitShare('ana', 1500), SplitShare('paula', -500)],
        ),
        _splitError(SplitError.negativeShare),
      );
    });

    test('rejects a member listed twice', () {
      expect(
        () => buildCustomSplit(
          totalCents: 1000,
          shares: const [SplitShare('ana', 500), SplitShare('ana', 500)],
        ),
        _splitError(SplitError.duplicateParticipant),
      );
    });

    test('rejects an empty split and a non-positive total', () {
      expect(
        () => buildCustomSplit(totalCents: 1000, shares: const []),
        _splitError(SplitError.noParticipants),
      );
      expect(
        () => buildCustomSplit(
          totalCents: -100,
          shares: const [SplitShare('ana', -100)],
        ),
        _splitError(SplitError.totalNotPositive),
      );
    });
  });

  test('remainingCents tells the form how much is left to assign', () {
    expect(
      remainingCents(
        totalCents: 2000,
        shares: const [SplitShare('ana', 1000), SplitShare('paula', 999)],
      ),
      1,
    );
    expect(remainingCents(totalCents: 2000, shares: const []), 2000);
  });
}
