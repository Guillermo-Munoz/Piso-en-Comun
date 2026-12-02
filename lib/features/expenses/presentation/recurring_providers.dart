import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/supabase_recurring_repository.dart';
import '../domain/expense_template.dart';
import '../domain/recurring_repository.dart';

final recurringRepositoryProvider = Provider<RecurringRepository>(
  (ref) => SupabaseRecurringRepository(Supabase.instance.client),
);

final expenseTemplatesProvider = FutureProvider.autoDispose
    .family<List<ExpenseTemplate>, String>((ref, flatId) async {
      ref.watch(currentUserProvider);
      return ref.watch(recurringRepositoryProvider).fetchTemplates(flatId);
    });

/// Template id -> generated expense id for one flat and month (first day).
final generatedTemplatesProvider = FutureProvider.autoDispose
    .family<Map<String, String>, ({String flatId, DateTime month})>((
      ref,
      key,
    ) async {
      ref.watch(currentUserProvider);
      return ref
          .watch(recurringRepositoryProvider)
          .fetchGeneratedTemplateIds(key.flatId, key.month);
    });

void refreshTemplates(WidgetRef ref, String flatId) =>
    ref.invalidate(expenseTemplatesProvider(flatId));
