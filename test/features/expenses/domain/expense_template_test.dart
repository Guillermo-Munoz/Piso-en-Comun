import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/expenses/domain/expense.dart';
import 'package:piso_en_comun/features/expenses/domain/expense_template.dart';
import 'package:piso_en_comun/features/expenses/domain/split.dart';

void main() {
  test('a row with embedded splits becomes a template with ordered shares', () {
    final template = ExpenseTemplate.fromRow({
      'id': 't1',
      'flat_id': 'flat-1',
      'title': 'Alquiler',
      'amount_cents': 90000,
      'category': 'bills',
      'paid_by': 'paula',
      'split_mode': 'custom',
      'day_of_month': 3,
      'expense_template_splits': [
        {'user_id': 'marcos', 'amount_cents': 20000, 'position': 2},
        {'user_id': 'paula', 'amount_cents': 40000, 'position': 0},
        {'user_id': 'ana', 'amount_cents': 30000, 'position': 1},
      ],
    });

    expect(template.id, 't1');
    expect(template.flatId, 'flat-1');
    expect(template.title, 'Alquiler');
    expect(template.amountCents, 90000);
    expect(template.category, ExpenseCategory.bills);
    expect(template.paidBy, 'paula');
    expect(template.splitMode, SplitMode.custom);
    expect(template.dayOfMonth, 3);
    expect(template.shares, const [
      SplitShare('paula', 40000),
      SplitShare('ana', 30000),
      SplitShare('marcos', 20000),
    ]);
  });
}
