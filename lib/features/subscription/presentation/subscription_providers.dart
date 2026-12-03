import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/supabase_subscription_repository.dart';
import '../domain/subscription.dart';
import '../domain/subscription_repository.dart';

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>(
  (ref) => SupabaseSubscriptionRepository(Supabase.instance.client),
);

/// The signed-in user's subscription; null if they never subscribed.
final mySubscriptionProvider = FutureProvider.autoDispose<Subscription?>((ref) {
  ref.watch(currentUserProvider);
  return ref.watch(subscriptionRepositoryProvider).fetch();
});
