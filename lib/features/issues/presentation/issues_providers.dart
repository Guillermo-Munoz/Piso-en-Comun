import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/supabase_issues_repository.dart';
import '../domain/issue.dart';
import '../domain/issues_repository.dart';

final issuesRepositoryProvider = Provider<IssuesRepository>(
  (ref) => SupabaseIssuesRepository(Supabase.instance.client),
);

/// The flat's breakdowns, pending first.
final issuesProvider = FutureProvider.autoDispose
    .family<List<FlatIssue>, String>((ref, flatId) async {
      ref.watch(currentUserProvider);
      return ref.watch(issuesRepositoryProvider).fetchIssues(flatId);
    });

/// Pending breakdowns for the flat home's summary row; null while loading
/// or after a failed load.
final pendingIssuesCountProvider = Provider.autoDispose.family<int?, String>(
  (ref, flatId) => ref
      .watch(issuesProvider(flatId))
      .value
      ?.where((issue) => !issue.isFixed)
      .length,
);

/// A signed URL per photo path, kept so rebuilds reuse the same URL (and
/// Image.network its cached image). It is signed again shortly before the
/// URL expires.
final issuePhotoUrlProvider = FutureProvider.autoDispose.family<Uri, String>((
  ref,
  path,
) async {
  final url = await ref.watch(issuesRepositoryProvider).photoUrl(path);
  final link = ref.keepAlive();
  final renew = Timer(issuePhotoUrlLifetime - const Duration(minutes: 5), () {
    link.close();
    ref.invalidateSelf();
  });
  ref.onDispose(renew.cancel);
  return url;
});
