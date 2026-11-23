import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exceptions.dart';
import '../../../core/formatting/dates.dart';
import '../domain/activity.dart';
import '../domain/agenda_repository.dart';

class SupabaseAgendaRepository implements AgendaRepository {
  SupabaseAgendaRepository(this._client);

  final SupabaseClient _client;

  static const _columns =
      'id, flat_id, created_by, title, date, start_time, end_time, category, '
      'area, notes';

  @override
  Future<List<Activity>> fetchActivities(String flatId) async {
    final rows = await _client
        .from('activities')
        .select(_columns)
        .eq('flat_id', flatId)
        .order('date')
        .order('start_time');
    return [for (final row in rows) _fromRow(row)];
  }

  @override
  Stream<void> watchChanges(String flatId) {
    late final RealtimeChannel channel;
    final controller = StreamController<void>(
      onCancel: () => _client.removeChannel(channel),
    );
    channel = _client
        .channel('agenda:$flatId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'activities',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'flat_id',
            value: flatId,
          ),
          callback: (_) => controller.add(null),
        )
        .subscribe((status, _) {
          // Also after a reconnection: changes made while offline produced
          // no events, so the agenda must be read again.
          if (status == RealtimeSubscribeStatus.subscribed &&
              !controller.isClosed) {
            controller.add(null);
          }
        });
    return controller.stream;
  }

  @override
  Future<void> create(ActivityDraft draft) async {
    try {
      await _client.from('activities').insert({
        'id': draft.id,
        'flat_id': draft.flatId,
        ..._editableColumns(draft),
      });
    } on PostgrestException catch (error) {
      // Same id already saved: a retry or double tap of the same request.
      if (error.code != '23505') rethrow;
    }
  }

  @override
  Future<void> update(ActivityDraft draft) async {
    // No row back means RLS filtered it out: nothing was saved.
    final rows = await _client
        .from('activities')
        .update(_editableColumns(draft))
        .eq('id', draft.id)
        .select('id');
    if (rows.isEmpty) throw const NotFoundException();
  }

  @override
  Future<void> delete(String activityId) async {
    final rows = await _client
        .from('activities')
        .delete()
        .eq('id', activityId)
        .select('id');
    if (rows.isEmpty) throw const NotFoundException();
  }

  Map<String, dynamic> _editableColumns(ActivityDraft draft) => {
    'title': draft.title.trim(),
    'date': toDbDate(draft.date),
    'start_time': draft.startTime.toDb(),
    'end_time': draft.endTime?.toDb(),
    'category': draft.category.dbValue,
    'area': _blankToNull(draft.area),
    'notes': _blankToNull(draft.notes),
  };

  Activity _fromRow(Map<String, dynamic> row) => Activity(
    id: row['id'] as String,
    flatId: row['flat_id'] as String,
    createdBy: row['created_by'] as String,
    title: row['title'] as String,
    date: parseDbDate(row['date'] as String),
    startTime: LocalTime.parse(row['start_time'] as String),
    endTime: switch (row['end_time']) {
      final String value => LocalTime.parse(value),
      _ => null,
    },
    category: ActivityCategory.parse(row['category'] as String),
    area: row['area'] as String?,
    notes: row['notes'] as String?,
  );

  String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
