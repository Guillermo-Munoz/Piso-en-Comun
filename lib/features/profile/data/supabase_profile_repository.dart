import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/profile.dart';
import '../domain/profile_repository.dart';

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Profile> fetch(String userId) async {
    final row = await _client
        .from('profiles')
        .select('id, display_name')
        .eq('id', userId)
        .single();
    return _fromRow(row);
  }

  @override
  Future<Profile> updateDisplayName(String userId, String displayName) async {
    // `.single()` fails if RLS filtered the row out, so a rejected update
    // never looks like a success.
    final row = await _client
        .from('profiles')
        .update({'display_name': displayName.trim()})
        .eq('id', userId)
        .select('id, display_name')
        .single();
    return _fromRow(row);
  }

  Profile _fromRow(Map<String, dynamic> row) => Profile(
    id: row['id'] as String,
    displayName: row['display_name'] as String,
  );
}
