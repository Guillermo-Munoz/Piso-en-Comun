import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/supabase_profile_repository.dart';
import '../domain/profile.dart';
import '../domain/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => SupabaseProfileRepository(Supabase.instance.client),
);

/// Profile of the signed in user. Rebuilt from scratch whenever the account
/// changes, so nothing from a previous session survives a sign out.
final currentProfileProvider = FutureProvider<Profile?>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;
  return ref.watch(profileRepositoryProvider).fetch(user.id);
});

/// Signed URL of a profile photo, kept per path: Image.network caches by
/// URL, so rebuilds must not sign a new one. A new photo is a new path. The
/// URL lasts an hour; an unused one is dropped before it expires.
final profilePhotoUrlProvider = FutureProvider.autoDispose.family<Uri, String>((
  ref,
  avatarPath,
) async {
  ref.watch(currentUserProvider);
  final url = await ref.watch(profileRepositoryProvider).photoUrl(avatarPath);
  final link = ref.keepAlive();
  // Signed for an hour: sign again shortly before, so a screen still
  // showing the photo gets a fresh URL instead of a broken image.
  final renew = Timer(const Duration(minutes: 50), () {
    link.close();
    ref.invalidateSelf();
  });
  ref.onDispose(renew.cancel);
  return url;
});
