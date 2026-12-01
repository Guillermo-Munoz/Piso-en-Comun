import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exceptions.dart';
import '../../../core/formatting/dates.dart';
import '../domain/flat.dart';
import '../domain/flats_repository.dart';

class SupabaseFlatsRepository implements FlatsRepository {
  SupabaseFlatsRepository(this._client);

  final SupabaseClient _client;

  static const _flatColumns =
      'id, title, address, start_date, end_date, description, archived_at';

  @override
  Future<List<MyFlat>> fetchMyFlats(String userId) async {
    final rows = await _client
        .from('flat_members')
        .select('role, flats($_flatColumns)')
        .eq('user_id', userId);
    return [for (final row in rows) _myFlatFromRow(row)];
  }

  @override
  Future<MyFlat> fetchFlat({
    required String flatId,
    required String userId,
  }) async {
    final row = await _client
        .from('flat_members')
        .select('role, flats($_flatColumns)')
        .eq('flat_id', flatId)
        .eq('user_id', userId)
        .maybeSingle();
    // No row: the flat does not exist or the user is not a member.
    if (row == null) throw const NotFoundException();
    return _myFlatFromRow(row);
  }

  static FlatMember _memberFromRow(Map<String, dynamic> row) {
    final profile = row['profiles'] as Map<String, dynamic>;
    return FlatMember(
      userId: row['user_id'] as String,
      displayName: profile['display_name'] as String,
      role: FlatRole.parse(row['role'] as String),
      joinedAt: DateTime.parse(row['joined_at'] as String).toLocal(),
      isDeleted: profile['deleted_at'] != null,
    );
  }

  @override
  Future<List<FlatMember>> fetchMembers(String flatId) async {
    final rows = await _client
        .from('flat_members')
        .select('user_id, role, joined_at, profiles(display_name, deleted_at)')
        .eq('flat_id', flatId)
        .order('joined_at');
    return rows.map(_memberFromRow).toList();
  }

  @override
  Future<Flat> createFlat(FlatDraft draft) async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'create_flat',
      params: {
        'p_id': draft.id,
        'p_title': draft.title,
        'p_address': draft.address,
        'p_start_date': toDbDate(draft.startDate),
        'p_end_date': toDbDate(draft.endDate),
        'p_description': draft.description,
      },
    );
    return _flatFromRow(row);
  }

  @override
  Future<Flat> updateFlat(FlatDraft draft) async {
    // `.single()` throws if RLS filtered the row out (not the owner, or the
    // flat was archived meanwhile), so a rejected edit is never "saved".
    final row = await _client
        .from('flats')
        .update({
          'title': draft.title.trim(),
          'address': draft.address.trim(),
          'start_date': toDbDate(draft.startDate),
          'end_date': toDbDate(draft.endDate),
          'description': _blankToNull(draft.description),
        })
        .eq('id', draft.id)
        .select(_flatColumns)
        .single();
    return _flatFromRow(row);
  }

  @override
  Future<Flat> setArchived({
    required String flatId,
    required bool archived,
  }) async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'set_flat_archived',
      params: {'p_flat_id': flatId, 'p_archived': archived},
    );
    return _flatFromRow(row);
  }

  MyFlat _myFlatFromRow(Map<String, dynamic> row) => MyFlat(
    flat: _flatFromRow(row['flats'] as Map<String, dynamic>),
    role: FlatRole.parse(row['role'] as String),
  );

  Flat _flatFromRow(Map<String, dynamic> row) => Flat(
    id: row['id'] as String,
    title: row['title'] as String,
    address: row['address'] as String,
    startDate: parseDbDate(row['start_date'] as String),
    endDate: parseDbDate(row['end_date'] as String),
    description: row['description'] as String?,
    archivedAt: switch (row['archived_at']) {
      final String value => DateTime.parse(value).toLocal(),
      _ => null,
    },
  );

  String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
