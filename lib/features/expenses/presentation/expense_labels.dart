import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/money/money.dart';
import '../domain/balance.dart';
import '../domain/expense.dart';

String expenseCategoryLabel(ExpenseCategory category) => switch (category) {
  ExpenseCategory.bills => 'Facturas',
  ExpenseCategory.cleaningSupplies => 'Productos de limpieza',
  ExpenseCategory.groceries => 'Compras de supermercado',
  ExpenseCategory.repairs => 'Pequeñas reparaciones',
  ExpenseCategory.other => 'Otros',
};

IconData expenseCategoryIcon(ExpenseCategory category) => switch (category) {
  ExpenseCategory.bills => Icons.receipt_long_outlined,
  ExpenseCategory.cleaningSupplies => Icons.cleaning_services_outlined,
  ExpenseCategory.groceries => Icons.local_grocery_store_outlined,
  ExpenseCategory.repairs => Icons.build_outlined,
  ExpenseCategory.other => Icons.more_horiz,
};

/// Words, not only colours, so the balance reads without telling colours
/// apart: "Debe recibir +72,00 €", "Debe aportar −42,00 €", "Al día".
String balanceLabel(MemberBalance balance) => switch (balance.status) {
  BalanceStatus.mustReceive =>
    'Debe recibir ${formatCents(balance.balanceCents, signed: true)}',
  BalanceStatus.mustPay =>
    'Debe aportar ${formatCents(balance.balanceCents, signed: true)}',
  BalanceStatus.settled => 'Al día',
};

IconData balanceIcon(BalanceStatus status) => switch (status) {
  BalanceStatus.mustReceive => Icons.south_west,
  BalanceStatus.mustPay => Icons.north_east,
  BalanceStatus.settled => Icons.check_circle_outline,
};

Color balanceColor(BalanceStatus status, BuildContext context) =>
    switch (status) {
      BalanceStatus.mustReceive => FridgeColors.of(context).credit,
      BalanceStatus.mustPay => FridgeColors.of(context).debit,
      BalanceStatus.settled => Theme.of(context).colorScheme.onSurfaceVariant,
    };
