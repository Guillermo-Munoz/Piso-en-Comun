import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/supabase_admin_repository.dart';
import '../domain/admin.dart';
import '../domain/admin_repository.dart';

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => SupabaseAdminRepository(Supabase.instance.client),
);

/// Whether the signed-in user is the app administrator; false without a
/// session, without asking the server.
final isAppAdminProvider = FutureProvider.autoDispose<bool>((ref) async {
  if (ref.watch(currentUserProvider) == null) return false;
  return ref.watch(adminRepositoryProvider).isAdmin();
});

final adminStatsProvider = FutureProvider.autoDispose<AdminStats>(
  (ref) => ref.watch(adminRepositoryProvider).stats(),
);

final adminUsersProvider = FutureProvider.autoDispose<List<AdminUser>>(
  (ref) => ref.watch(adminRepositoryProvider).users(),
);

final adminFlatsProvider = FutureProvider.autoDispose<List<AdminFlat>>(
  (ref) => ref.watch(adminRepositoryProvider).flats(),
);

final adminAuditLogProvider = FutureProvider.autoDispose<List<AuditEntry>>(
  (ref) => ref.watch(adminRepositoryProvider).auditLog(),
);

final adminInvoicesProvider = FutureProvider.autoDispose<List<AdminInvoice>>(
  (ref) => ref.watch(adminRepositoryProvider).invoices(),
);
