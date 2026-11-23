import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/expenses/domain/expense.dart';
import 'package:piso_en_comun/features/expenses/domain/split.dart';
import 'package:piso_en_comun/features/expenses/domain/split_editor.dart';

void main() {
  test(
    'equal mode previews the exact share of each person in selection order',
    () {
      const editor = SplitEditor(
        mode: SplitMode.equal,
        totalCents: 1000,
        selected: ['marcos', 'paula', 'ana'],
      );

      expect(editor.shares, const [
        SplitShare('marcos', 334),
        SplitShare('paula', 333),
        SplitShare('ana', 333),
      ]);
      expect(editor.canSave, isTrue);
    },
  );

  test('equal mode cannot be saved without participants or a total', () {
    expect(
      const SplitEditor(
        mode: SplitMode.equal,
        totalCents: 1000,
        selected: [],
      ).canSave,
      isFalse,
    );
    expect(
      const SplitEditor(
        mode: SplitMode.equal,
        totalCents: null,
        selected: ['ana'],
      ).canSave,
      isFalse,
    );
  });

  test('custom mode only saves when the shares add up to the total', () {
    const short = SplitEditor(
      mode: SplitMode.custom,
      totalCents: 2000,
      custom: {'paula': 1000, 'ana': 999},
    );
    expect(short.remainingCents, 1);
    expect(short.canSave, isFalse);

    const exact = SplitEditor(
      mode: SplitMode.custom,
      totalCents: 2000,
      custom: {'paula': 1000, 'ana': 1000},
    );
    expect(exact.remainingCents, 0);
    expect(exact.canSave, isTrue);
    expect(exact.shares, const [
      SplitShare('paula', 1000),
      SplitShare('ana', 1000),
    ]);

    const over = SplitEditor(
      mode: SplitMode.custom,
      totalCents: 2000,
      custom: {'paula': 2001},
    );
    expect(over.remainingCents, -1);
    expect(over.canSave, isFalse);
  });

  test('custom mode ignores people without an amount', () {
    const editor = SplitEditor(
      mode: SplitMode.custom,
      totalCents: 1000,
      custom: {'paula': 1000, 'ana': null},
    );
    expect(editor.shares, const [SplitShare('paula', 1000)]);
  });

  test('toggling keeps the order in which people were selected', () {
    const editor = SplitEditor(mode: SplitMode.equal, totalCents: 1000);
    final next = editor
        .toggle('ana')
        .toggle('paula')
        .toggle('marcos')
        .toggle('paula');
    expect(next.selected, ['ana', 'marcos']);
  });
}
