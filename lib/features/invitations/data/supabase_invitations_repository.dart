import 'package:supabase_flutter/supabase_flutter.dart';

import '../../flats/domain/flat.dart';
import '../domain/invitation.dart';
import '../domain/invitations_repository.dart';

class SupabaseInvitationsRepository implements InvitationsRepository {
  SupabaseInvitationsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<Invitation>> fetchInvitations(String flatId) async {
    final rows = await _client
        .from('flat_invitations')
        .select('id, email, role, created_at, expires_at, used_at, revoked_at')
        .eq('flat_id', flatId)
        .order('created_at', ascending: false);
    return [
      for (final row in rows)
        Invitation(
          id: row['id'] as String,
          email: row['email'] as String?,
          role: FlatRole.parse(row['role'] as String),
          createdAt: _time(row['created_at'])!,
          expiresAt: _time(row['expires_at'])!,
          usedAt: _time(row['used_at']),
          revokedAt: _time(row['revoked_at']),
        ),
    ];
  }

  @override
  Future<CreatedInvitation> create({
    required String flatId,
    required String email,
    required FlatRole role,
  }) async {
    final row = await _firstRow('create_invitation', {
      'p_flat_id': flatId,
      'p_email': email.trim(),
      'p_role': role.name,
    });
    return CreatedInvitation(
      invitationId: row['invitation_id'] as String,
      code: row['code'] as String,
      expiresAt: _time(row['expires_at'])!,
    );
  }

  @override
  Future<CreatedInvitation> createQr({
    required String flatId,
    required FlatRole role,
  }) async {
    final row = await _firstRow('create_qr_invitation', {
      'p_flat_id': flatId,
      'p_role': role.name,
    });
    return CreatedInvitation(
      invitationId: row['invitation_id'] as String,
      code: row['code'] as String,
      expiresAt: _time(row['expires_at'])!,
    );
  }

  @override
  Future<void> sendInvitationEmail({
    required String invitationId,
    required String code,
  }) => _client.functions.invoke(
    'send-invitation-email',
    body: {'invitation_id': invitationId, 'code': code},
  );

  @override
  Future<void> revoke(String invitationId) => _client.rpc(
    'revoke_invitation',
    params: {'p_invitation_id': invitationId},
  );

  @override
  Future<JoinResult> accept(String code) async {
    final row = await _firstRow('accept_invitation', {'p_code': code});
    return JoinResult(
      flatId: row['flat_id'] as String,
      role: FlatRole.parse(row['role'] as String),
      alreadyMember: row['already_member'] as bool,
    );
  }

  @override
  Future<void> changeMemberRole({
    required String flatId,
    required String userId,
    required FlatRole role,
  }) => _client.rpc(
    'change_member_role',
    params: {'p_flat_id': flatId, 'p_user_id': userId, 'p_role': role.name},
  );

  /// Functions returning a table come back as a list with one row.
  Future<Map<String, dynamic>> _firstRow(
    String function,
    Map<String, dynamic> params,
  ) async {
    final rows = await _client.rpc<List<dynamic>>(function, params: params);
    return rows.first as Map<String, dynamic>;
  }

  DateTime? _time(Object? value) =>
      value is String ? DateTime.parse(value).toLocal() : null;
}
