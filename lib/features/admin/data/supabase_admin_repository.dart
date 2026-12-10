import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/admin.dart';
import '../domain/admin_repository.dart';

class SupabaseAdminRepository implements AdminRepository {
  SupabaseAdminRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<bool> isAdmin() async =>
      await _client.rpc<bool>('is_app_admin') == true;

  @override
  Future<AdminOverview> overview() async {
    final rows = await _client.rpc<List<dynamic>>('admin_overview');
    final row = rows.first as Map<String, dynamic>;
    return AdminOverview(
      users: row['users'] as int,
      blockedUsers: row['blocked_users'] as int,
      flats: row['flats'] as int,
      archivedFlats: row['archived_flats'] as int,
      expenses: row['expenses'] as int,
    );
  }

  @override
  Future<List<AdminUser>> users() async {
    final rows = await _client.rpc<List<dynamic>>('admin_users');
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        AdminUser(
          id: row['id'] as String,
          displayName: row['display_name'] as String,
          email: row['email'] as String? ?? '',
          createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
          isBlocked: row['blocked_at'] != null,
          isAdmin: row['is_admin'] as bool,
          flatCount: row['flat_count'] as int,
        ),
    ];
  }

  @override
  Future<List<AdminFlat>> flats() async {
    final rows = await _client.rpc<List<dynamic>>('admin_flats');
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        AdminFlat(
          id: row['id'] as String,
          title: row['title'] as String,
          ownerName: row['owner_name'] as String?,
          memberCount: row['member_count'] as int,
          isArchived: row['archived_at'] != null,
          createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
        ),
    ];
  }

  @override
  Future<void> setUserBlocked(String userId, {required bool blocked}) =>
      _client.rpc<void>(
        'admin_set_user_blocked',
        params: {'p_user_id': userId, 'p_blocked': blocked},
      );

  @override
  Future<void> setFlatArchived(String flatId, {required bool archived}) =>
      _client.rpc<void>(
        'admin_set_flat_archived',
        params: {'p_flat_id': flatId, 'p_archived': archived},
      );

  @override
  Future<void> deleteFlat(String flatId) =>
      _client.rpc<void>('admin_delete_flat', params: {'p_flat_id': flatId});
}
