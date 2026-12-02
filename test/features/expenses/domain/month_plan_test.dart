import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/expenses/domain/expense.dart';
import 'package:piso_en_comun/features/expenses/domain/expense_template.dart';
import 'package:piso_en_comun/features/expenses/domain/month_plan.dart';
import 'package:piso_en_comun/features/expenses/domain/split.dart';

ExpenseTemplate _template({
  String id = 'rent',
  int amount = 9000,
  SplitMode mode = SplitMode.equal,
  List<SplitShare>? shares,
  int day = 5,
}) => ExpenseTemplate(
  id: id,
  flatId: 'flat-1',
  title: 'Internet',
  amountCents: amount,
  category: ExpenseCategory.bills,
  paidBy: 'paula',
  splitMode: mode,
  dayOfMonth: day,
  shares:
      shares ??
      splitEqually(
        totalCents: amount,
        participantIds: ['ana', 'paula', 'marcos'],
      ),
);

void main() {
  group('months', () {
    test('firstOfMonth drops the day and time', () {
      expect(firstOfMonth(DateTime(2026, 12, 17, 13, 5)), DateTime(2026, 12));
    });

    test('addMonths crosses the year', () {
      expect(addMonths(DateTime(2026, 12), 1), DateTime(2027));
      expect(addMonths(DateTime(2027), -1), DateTime(2026, 12));
    });

    test('monthLabel is Spanish', () {
      expect(monthLabel(DateTime(2026, 12)), 'diciembre de 2026');
      expect(monthLabel(DateTime(2027, 1, 20)), 'enero de 2027');
    });

    test('the expense date is the month at the template day', () {
      final item = MonthPlanItem.fromTemplate(
        _template(day: 28),
        expenseId: 'e1',
      );
      expect(item.dateFor(DateTime(2027, 2)), DateTime(2027, 2, 28));
    });
  });

  group('adjusting the amount of a month', () {
    test('an equal split is recomputed in selection order and the template '
        'keeps its amount', () {
      final template = _template();
      final item = MonthPlanItem.fromTemplate(
        template,
        expenseId: 'e1',
      ).withAmount(9500);

      expect(item.editor.shares, const [
        SplitShare('ana', 3167),
        SplitShare('paula', 3167),
        SplitShare('marcos', 3166),
      ]);
      expect(template.amountCents, 9000);
      expect(template.shares.first.amountCents, 3000);
      expect(canGenerate([item]), isTrue);
    });

    test('a custom split keeps its shares and blocks generation until they '
        'add up to the new total', () {
      final template = _template(
        mode: SplitMode.custom,
        shares: const [SplitShare('paula', 6000), SplitShare('ana', 3000)],
      );
      var item = MonthPlanItem.fromTemplate(template, expenseId: 'e1');
      expect(canGenerate([item]), isTrue);

      item = item.withAmount(9600);
      expect(item.editor.custom, {'paula': 6000, 'ana': 3000});
      expect(item.editor.remainingCents, 600);
      expect(canGenerate([item]), isFalse);

      item = item.withCustomShare('ana', 3600);
      expect(canGenerate([item]), isTrue);
      expect(item.editor.shares, const [
        SplitShare('paula', 6000),
        SplitShare('ana', 3600),
      ]);
      expect(template.amountCents, 9000);
    });

    test('an empty or too large amount blocks generation', () {
      final item = MonthPlanItem.fromTemplate(_template(), expenseId: 'e1');
      expect(canGenerate([item.withAmount(null)]), isFalse);
      expect(canGenerate([item.withAmount(maxExpenseCents + 1)]), isFalse);
    });
  });

  group('what is generated', () {
    final plan = buildMonthPlan(
      templates: [
        _template(id: 'rent'),
        _template(id: 'internet', amount: 3000),
      ],
      generated: {'rent': 'old-expense'},
      newId: () => 'new-expense',
    );

    test('an already generated template is marked and not included', () {
      expect(plan[0].isAlreadyGenerated, isTrue);
      expect(plan[0].generatedExpenseId, 'old-expense');
      expect(plan[0].willGenerate, isFalse);
      expect(plan[1].isAlreadyGenerated, isFalse);
      expect(plan[1].willGenerate, isTrue);
    });

    test('already generated and unticked items are left out', () {
      expect(
        [for (final item in toRpcItems(plan)) item['template_id']],
        ['internet'],
      );
      expect(toRpcItems([plan[0], plan[1].withIncluded(false)]), isEmpty);
    });

    test('nothing to generate disables generation', () {
      expect(canGenerate([plan[0]]), isFalse);
      expect(canGenerate([plan[0], plan[1].withIncluded(false)]), isFalse);
      expect(canGenerate(const []), isFalse);
    });

    test('an unticked invalid item does not block the others', () {
      expect(
        canGenerate([plan[1], plan[1].withAmount(null).withIncluded(false)]),
        isTrue,
      );
    });

    test('toRpcItems matches the contract JSON exactly', () {
      final item = plan[1].withAmount(3001);
      expect(
        jsonEncode(toRpcItems([item])),
        jsonEncode([
          {
            'template_id': 'internet',
            'expense_id': 'new-expense',
            'amount_cents': 3001,
            'splits': [
              {'user_id': 'ana', 'amount_cents': 1001},
              {'user_id': 'paula', 'amount_cents': 1000},
              {'user_id': 'marcos', 'amount_cents': 1000},
            ],
          },
        ]),
      );
    });

    test('the expense id is generated once per item', () {
      var calls = 0;
      final items = buildMonthPlan(
        templates: [_template()],
        generated: const {},
        newId: () => 'id-${calls++}',
      );
      final adjusted = items.single.withAmount(100).withAmount(200);
      expect(adjusted.expenseId, 'id-0');
      expect(calls, 1);
    });
  });
}
