import 'activity.dart';

enum AgendaSignal {
  /// The agenda may have changed (a change on another device, or the first
  /// subscription).
  changed,

  /// The connection came back after being lost: changes made meanwhile sent
  /// no events, so the agenda must be read again.
  reconnected,
}

abstract interface class AgendaRepository {
  Future<List<Activity>> fetchActivities(String flatId);

  /// Emits whenever the flat's agenda may have changed. Listeners reload;
  /// signals carry no data.
  Stream<AgendaSignal> watchChanges(String flatId);

  /// Repeating it with the same draft id does not create a second activity.
  Future<void> create(ActivityDraft draft);

  Future<void> update(ActivityDraft draft);

  Future<void> delete(String activityId);
}
