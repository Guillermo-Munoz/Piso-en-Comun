import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../flats/presentation/flats_providers.dart';
import '../data/supabase_expenses_repository.dart';
import '../domain/balance.dart';
import '../domain/expense.dart';
import '../domain/expenses_repository.dart';

final expensesRepositoryProvider = Provider<ExpensesRepository>(
  (ref) => SupabaseExpensesRepository(Supabase.instance.client),
);

final expensesProvider = FutureProvider.autoDispose
    .family<List<Expense>, String>((ref, flatId) async {
      ref.watch(currentUserProvider);
      return ref.watch(expensesRepositoryProvider).fetchExpenses(flatId);
    });

/// The flat balance, computed in Dart from the expenses and members with the
/// tested rules of `balance.dart`.
final balanceProvider = FutureProvider.autoDispose
    .family<BalanceSummary, String>((ref, flatId) async {
      final members = await ref.watch(flatMembersProvider(flatId).future);
      final expenses = await ref.watch(expensesProvider(flatId).future);
      return computeBalances(
        memberIds: [for (final member in members) member.userId],
        expenses: [for (final expense in expenses) expense.toRecord()],
      );
    });

void refreshExpenses(WidgetRef ref, String flatId) {
  ref.invalidate(expensesProvider(flatId));
  ref.invalidate(flatMembersProvider(flatId));
}
