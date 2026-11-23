import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/supabase_invitations_repository.dart';
import '../domain/invitation.dart';
import '../domain/invitations_repository.dart';

final invitationsRepositoryProvider = Provider<InvitationsRepository>(
  (ref) => SupabaseInvitationsRepository(Supabase.instance.client),
);

final flatInvitationsProvider = FutureProvider.family<List<Invitation>, String>(
  (ref, flatId) async {
    ref.watch(currentUserProvider);
    return ref.watch(invitationsRepositoryProvider).fetchInvitations(flatId);
  },
);
