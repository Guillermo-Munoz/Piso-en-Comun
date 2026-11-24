import 'activity.dart';

abstract interface class AgendaRepository {
  Future<List<Activity>> fetchActivities(String flatId);

  /// Emits whenever the flat's agenda may have changed: a change made on
  /// another device, or a (re)connection after which events could have been
  /// missed. Listeners reload; events carry no data.
  Stream<void> watchChanges(String flatId);

  /// Repeating it with the same draft id does not create a second activity.
  Future<void> create(ActivityDraft draft);

  Future<void> update(ActivityDraft draft);

  Future<void> delete(String activityId);
}
