import 'dart:async';

import 'package:piso_en_comun/features/agenda/domain/activity.dart';
import 'package:piso_en_comun/features/agenda/domain/agenda_repository.dart';

/// In-memory [AgendaRepository]. [emitChange] simulates a Realtime event
/// from another device; [fetchCalls] counts reloads.
class FakeAgendaRepository implements AgendaRepository {
  FakeAgendaRepository([List<Activity>? activities])
    : activities = activities ?? [];

  List<Activity> activities;
  int fetchCalls = 0;
  final _changes = StreamController<AgendaSignal>.broadcast();
  final saved = <ActivityDraft>[];
  Object? saveError;
  Completer<void>? saveCompleter;
  int saveCalls = 0;

  void emitChange() => _changes.add(AgendaSignal.changed);

  /// The connection came back after being lost.
  void emitReconnected() => _changes.add(AgendaSignal.reconnected);

  @override
  Future<List<Activity>> fetchActivities(String flatId) async {
    fetchCalls++;
    return List.of(activities);
  }

  @override
  Stream<AgendaSignal> watchChanges(String flatId) => _changes.stream;

  @override
  Future<void> create(ActivityDraft draft) async {
    saveCalls++;
    await saveCompleter?.future;
    if (saveError case final error?) throw error;
    saved.add(draft);
  }

  @override
  Future<void> update(ActivityDraft draft) async {
    saveCalls++;
    await saveCompleter?.future;
    if (saveError case final error?) throw error;
    saved.add(draft);
  }

  @override
  Future<void> delete(String activityId) async {}
}
