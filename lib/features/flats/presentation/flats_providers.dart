import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/supabase_flats_repository.dart';
import '../domain/flat.dart';
import '../domain/flats_repository.dart';

final flatsRepositoryProvider = Provider<FlatsRepository>(
  (ref) => SupabaseFlatsRepository(Supabase.instance.client),
);

/// Every provider here watches [currentUserProvider], so a sign out or an
/// account change drops the previous account's flats.
final myFlatsProvider = FutureProvider<List<MyFlat>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];
  return ref.watch(flatsRepositoryProvider).fetchMyFlats(user.id);
});

final flatProvider = FutureProvider.family<MyFlat, String>((ref, flatId) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) throw StateError('Not signed in');
  return ref
      .watch(flatsRepositoryProvider)
      .fetchFlat(flatId: flatId, userId: user.id);
});

final flatMembersProvider = FutureProvider.family<List<FlatMember>, String>((
  ref,
  flatId,
) async {
  ref.watch(currentUserProvider);
  return ref.watch(flatsRepositoryProvider).fetchMembers(flatId);
});

/// Reloads everything that shows [flatId] after a change.
void refreshFlat(WidgetRef ref, String flatId) {
  ref.invalidate(myFlatsProvider);
  ref.invalidate(flatProvider(flatId));
  ref.invalidate(flatMembersProvider(flatId));
}
