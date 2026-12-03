import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/subscription.dart';
import '../domain/subscription_repository.dart';

class SupabaseSubscriptionRepository implements SubscriptionRepository {
  SupabaseSubscriptionRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Subscription?> fetch() async {
    final rows = await _client.rpc<List<dynamic>>('my_subscription');
    if (rows.isEmpty) return null;
    final row = rows.first as Map<String, dynamic>;
    return Subscription(
      hasAccess: row['has_access'] as bool,
      status: SubscriptionStatus.parse(row['status'] as String),
      trialEnd: _date(row['trial_end']),
      currentPeriodEnd: _date(row['current_period_end']),
    );
  }

  @override
  Future<Uri> checkoutUrl() async {
    try {
      return await _urlFrom('create-subscription-checkout');
    } on FunctionException catch (error) {
      // 409: a subscription that is live or waiting for a payment exists.
      if (error.status == 409) throw const AlreadySubscribed();
      rethrow;
    }
  }

  @override
  Future<Uri> portalUrl() => _urlFrom('create-portal-session');

  Future<Uri> _urlFrom(String function) async {
    final response = await _client.functions.invoke(function);
    final url = (response.data as Map<String, dynamic>)['url'] as String;
    return Uri.parse(url);
  }

  static DateTime? _date(Object? value) =>
      value == null ? null : DateTime.parse(value as String).toLocal();
}
