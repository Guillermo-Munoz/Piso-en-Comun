import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/expenses/domain/balance.dart';
import 'package:piso_en_comun/features/expenses/domain/expense.dart';
import 'package:piso_en_comun/features/expenses/domain/split.dart';
import 'package:piso_en_comun/features/expenses/presentation/closing_report.dart';
import 'package:piso_en_comun/features/expenses/presentation/expense_labels.dart';
import 'package:piso_en_comun/features/expenses/presentation/expense_stats_view.dart';
import 'package:piso_en_comun/features/expenses/presentation/expenses_providers.dart';
import 'package:piso_en_comun/features/expenses/presentation/expenses_screen.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';
import 'package:piso_en_comun/l10n/l10n.dart';

import '../../auth/fake_auth_repository.dart';
import '../../flats/fake_flats_repository.dart';
import '../fake_expenses_repository.dart';

const _paula = SignedIn(AppUser(id: 'paula', email: 'paula@test.local'));

final _members = [
  for (final (id, name) in [
    ('paula', 'Paula'),
    ('ana', 'Ana'),
    ('marcos', 'Marcos'),
  ])
    FlatMember(
      userId: id,
      displayName: name,
      role: id == 'paula' ? FlatRole.owner : FlatRole.editor,
      joinedAt: DateTime(2026, 9, 1),
    ),
];

Expense _bill(String id, int amount, List<String> people) => Expense(
  id: id,
  flatId: 'flat-1',
  createdBy: 'paula',
  paidBy: 'paula',
  title: 'Bill $id',
  amountCents: amount,
  date: DateTime(2026, 10, 2),
  category: ExpenseCategory.bills,
  splitMode: SplitMode.equal,
  shares: splitEqually(totalCents: amount, participantIds: people),
);

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));
  setUp(() => Intl.defaultLocale = 'en');
  tearDown(() => Intl.defaultLocale = null);

  testWidgets('the expenses summary and statistics are shown in English', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(800, 1800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository(_paula)),
          flatsRepositoryProvider.overrideWithValue(
            FakeFlatsRepository(
              myFlat: MyFlat(flat: testFlat(), role: FlatRole.owner),
              members: _members,
            ),
          ),
          expensesRepositoryProvider.overrideWithValue(
            FakeExpensesRepository([
              _bill('e1', 9000, ['paula', 'ana', 'marcos']),
              _bill('e2', 2400, ['paula', 'ana']),
            ]),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: ExpensesScreen(flatId: 'flat-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Expenses'), findsWidgets);
    expect(find.text('New expense'), findsOneWidget);
    expect(find.text('Paid by: everyone'), findsWidgets);
    expect(find.text('Oct 2, 2026 · Paid by Paula'), findsNWidgets(2));

    await tester.tap(find.text('Summary'));
    await tester.pumpAndSettle();

    expect(find.text('Total spent'), findsOneWidget);
    expect(find.text('€114.00'), findsOneWidget);
    expect(find.text('Is owed +€72.00'), findsOneWidget);
    expect(find.text('Owes −€42.00'), findsOneWidget);
    expect(find.text('Owes −€30.00'), findsOneWidget);
    expect(find.text('Paid €114.00 · Share €42.00'), findsOneWidget);

    await tester.tap(find.text('Statistics'));
    await tester.pumpAndSettle();
    final stats = find.byType(ExpenseStatsView);
    Finder inStats(String text) =>
        find.descendant(of: stats, matching: find.text(text));

    expect(inStats('2 expenses over 1 month'), findsOneWidget);
    expect(inStats('Spending per month'), findsOneWidget);
    expect(inStats('Oct'), findsOneWidget);
    expect(inStats('Bills'), findsOneWidget);
    expect(inStats('Who paid'), findsOneWidget);
  });

  test('labels, month names and the closing report are in English', () {
    expect(expenseCategoryLabel(ExpenseCategory.groceries), 'Groceries');
    expect(
      balanceLabel(
        const MemberBalance(memberId: 'a', paidCents: 0, assignedCents: 0),
      ),
      'Settled up',
    );
    expect(planMonthLabel(DateTime(2026, 12)), 'December 2026');

    const members = ['paula', 'ana'];
    final report = ClosingReport.from(
      flat: testFlat(archived: true),
      summary: computeBalances(
        memberIds: members,
        expenses: [
          ExpenseRecord(
            paidBy: 'paula',
            amountCents: 2400,
            shares: splitEqually(totalCents: 2400, participantIds: members),
          ),
        ],
      ),
      names: const {'paula': 'Paula', 'ana': 'Ana'},
      expenseCount: 1,
    );
    expect(report.closedOn, 'Closed on Jul 1, 2027');
    expect(report.expenseCount, '1 expense recorded');
    expect(report.transfers, ['Ana pays €12.00 to Paula']);
    expect(report.fileName, 'closing-piso-lavapies.pdf');
  });

  test('Spanish stays the default for month names', () {
    Intl.defaultLocale = null;
    expect(planMonthLabel(DateTime(2026, 12)), 'diciembre de 2026');
  });
}
