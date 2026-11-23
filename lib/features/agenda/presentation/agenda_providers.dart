import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/supabase_agenda_repository.dart';
import '../domain/activity.dart';
import '../domain/agenda_repository.dart';

final agendaRepositoryProvider = Provider<AgendaRepository>(
  (ref) => SupabaseAgendaRepository(Supabase.instance.client),
);

/// The agenda of a flat. Disposed when no screen shows it, so opening the
/// agenda again always reads it fresh.
final activitiesProvider = FutureProvider.autoDispose
    .family<List<Activity>, String>((ref, flatId) async {
      ref.watch(currentUserProvider);
      return ref.watch(agendaRepositoryProvider).fetchActivities(flatId);
    });

/// While watched, keeps a Realtime subscription for the flat and reloads
/// [activitiesProvider] on every change or reconnection.
final agendaLiveUpdatesProvider = Provider.autoDispose.family<void, String>((
  ref,
  flatId,
) {
  ref.watch(currentUserProvider);
  final subscription = ref
      .watch(agendaRepositoryProvider)
      .watchChanges(flatId)
      .listen((_) => ref.invalidate(activitiesProvider(flatId)));
  ref.onDispose(subscription.cancel);
});
