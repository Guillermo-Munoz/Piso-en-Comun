import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../app/theme.dart';
import '../../../core/money/money.dart';
import '../../../l10n/l10n.dart';
import '../domain/balance.dart';
import '../domain/expense.dart';
import '../domain/month_plan.dart';

/// The category's name in the app's language. Widgets pass `context.l10n`;
/// code without a context gets [currentL10n].
String expenseCategoryLabel(
  ExpenseCategory category, [
  AppLocalizations? l10n,
]) {
  final texts = l10n ?? currentL10n;
  return switch (category) {
    ExpenseCategory.bills => texts.expensesCategoryBills,
    ExpenseCategory.cleaningSupplies => texts.expensesCategoryCleaningSupplies,
    ExpenseCategory.groceries => texts.expensesCategoryGroceries,
    ExpenseCategory.repairs => texts.expensesCategoryRepairs,
    ExpenseCategory.other => texts.expensesCategoryOther,
  };
}

IconData expenseCategoryIcon(ExpenseCategory category) => switch (category) {
  ExpenseCategory.bills => Icons.receipt_long_outlined,
  ExpenseCategory.cleaningSupplies => Icons.cleaning_services_outlined,
  ExpenseCategory.groceries => Icons.local_grocery_store_outlined,
  ExpenseCategory.repairs => Icons.build_outlined,
  ExpenseCategory.other => Icons.more_horiz,
};

/// Words, not only colours, so the balance reads without telling colours
/// apart: "Debe recibir +72,00 €", "Debe aportar −42,00 €", "Al día".
String balanceLabel(MemberBalance balance, [AppLocalizations? l10n]) {
  final texts = l10n ?? currentL10n;
  final amount = formatCents(balance.balanceCents, signed: true);
  return switch (balance.status) {
    BalanceStatus.mustReceive => texts.expensesBalanceMustReceive(amount),
    BalanceStatus.mustPay => texts.expensesBalanceMustPay(amount),
    BalanceStatus.settled => texts.expensesBalanceSettled,
  };
}

IconData balanceIcon(BalanceStatus status) => switch (status) {
  BalanceStatus.mustReceive => Icons.south_west,
  BalanceStatus.mustPay => Icons.north_east,
  BalanceStatus.settled => Icons.check_circle_outline,
};

Color balanceColor(BalanceStatus status, BuildContext context) =>
    switch (status) {
      BalanceStatus.mustReceive => GlowColors.of(context).credit,
      BalanceStatus.mustPay => GlowColors.of(context).debit,
      BalanceStatus.settled => Theme.of(context).colorScheme.onSurfaceVariant,
    };

/// A sample amount for hints and validation messages, in the app's
/// language: "12,50" ("12.50" in English).
String get expenseAmountExample => formatCentsForInput(1250);

/// The month a plan generates, in the app's language: "diciembre de 2026"
/// ("December 2026" in English).
String planMonthLabel(DateTime month) => isEnglishChosen
    ? DateFormat('MMMM y', formatLocale).format(month)
    : monthLabel(month);
