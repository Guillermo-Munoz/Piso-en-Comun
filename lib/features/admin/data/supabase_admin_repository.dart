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
  Future<AdminStats> stats() async {
    final row = await _client.rpc<Map<String, dynamic>>('admin_stats');
    int n(String key) => (row[key] as num).toInt();
    List<MonthValue> months(String key, String field) => [
      for (final m in (row[key] as List).cast<Map<String, dynamic>>())
        MonthValue(
          DateTime.parse(m['month'] as String),
          (m[field] as num).toInt(),
        ),
    ];
    return AdminStats(
      usersTotal: n('users_total'),
      usersNew30d: n('users_new_30d'),
      usersNewPrev30d: n('users_new_prev_30d'),
      usersBlocked: n('users_blocked'),
      flatsTotal: n('flats_total'),
      flatsActive: n('flats_active'),
      flatsUpcoming: n('flats_upcoming'),
      flatsArchived: n('flats_archived'),
      issuesOpen: n('issues_open'),
      expensesTotal: n('expenses_total'),
      expensesMonthCents: n('expenses_month_cents'),
      expensesPrevMonthCents: n('expenses_prev_month_cents'),
      signupsByMonth: months('signups_by_month', 'count'),
      expensesByMonth: months('expenses_by_month', 'cents'),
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
          createdAt: _time(row['created_at'])!,
          lastSignInAt: _time(row['last_sign_in_at']),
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
          expenseCount: row['expense_count'] as int,
          expenseCents: (row['expense_cents'] as num).toInt(),
          startDate: DateTime.parse(row['start_date'] as String),
          endDate: DateTime.parse(row['end_date'] as String),
          isArchived: row['archived_at'] != null,
          createdAt: _time(row['created_at'])!,
        ),
    ];
  }

  @override
  Future<List<AuditEntry>> auditLog() async {
    final rows = await _client.rpc<List<dynamic>>('admin_audit_log');
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        AuditEntry(
          at: _time(row['created_at'])!,
          actorName: row['actor_name'] as String?,
          action: row['action'] as String,
          targetLabel: row['target_label'] as String,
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
  Future<List<AdminInvoice>> invoices() async {
    final rows = await _client.rpc<List<dynamic>>('admin_invoices');
    return rows.cast<Map<String, dynamic>>().map(AdminInvoice.fromRow).toList();
  }

  @override
  Future<void> deleteUser(String userId) =>
      _client.rpc<void>('admin_delete_user', params: {'p_user_id': userId});

  @override
  Future<void> setFlatArchived(String flatId, {required bool archived}) =>
      _client.rpc<void>(
        'admin_set_flat_archived',
        params: {'p_flat_id': flatId, 'p_archived': archived},
      );

  @override
  Future<void> deleteFlat(String flatId) =>
      _client.rpc<void>('admin_delete_flat', params: {'p_flat_id': flatId});

  static DateTime? _time(Object? value) =>
      value == null ? null : DateTime.parse(value as String).toLocal();
}
