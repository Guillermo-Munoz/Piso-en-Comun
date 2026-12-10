import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/supabase_admin_repository.dart';
import '../domain/admin.dart';
import '../domain/admin_repository.dart';

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => SupabaseAdminRepository(Supabase.instance.client),
);

/// Whether the signed-in user is the app administrator.
final isAppAdminProvider = FutureProvider.autoDispose<bool>((ref) {
  ref.watch(currentUserProvider);
  return ref.watch(adminRepositoryProvider).isAdmin();
});

final adminOverviewProvider = FutureProvider.autoDispose<AdminOverview>(
  (ref) => ref.watch(adminRepositoryProvider).overview(),
);

final adminUsersProvider = FutureProvider.autoDispose<List<AdminUser>>(
  (ref) => ref.watch(adminRepositoryProvider).users(),
);

final adminFlatsProvider = FutureProvider.autoDispose<List<AdminFlat>>(
  (ref) => ref.watch(adminRepositoryProvider).flats(),
);
