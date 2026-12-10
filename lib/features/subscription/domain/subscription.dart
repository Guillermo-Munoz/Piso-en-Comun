/// Premium subscription: a 30-day trial, then 1 € per month, unlocking only
/// the extras. Whether the user has access is decided by Supabase
/// (`public.my_subscription()`); this file only models that state. The words
/// for it live in `presentation/subscription_texts.dart`.
library;

/// Stripe's subscription statuses.
enum SubscriptionStatus {
  trialing,
  active,
  pastDue,
  canceled,
  unpaid,
  incomplete,
  incompleteExpired,
  paused;

  static SubscriptionStatus parse(String value) => switch (value) {
    'trialing' => trialing,
    'active' => active,
    'past_due' => pastDue,
    'canceled' => canceled,
    'unpaid' => unpaid,
    'incomplete' => incomplete,
    'incomplete_expired' => incompleteExpired,
    'paused' => paused,
    _ => throw ArgumentError.value(value, 'value', 'unknown status'),
  };
}

/// The signed-in user's subscription. The app never computes [hasAccess]:
/// it comes from the server, which also checks the period end date.
class Subscription {
  const Subscription({
    required this.hasAccess,
    required this.status,
    this.trialEnd,
    this.currentPeriodEnd,
  });

  final bool hasAccess;
  final SubscriptionStatus status;
  final DateTime? trialEnd;
  final DateTime? currentPeriodEnd;
}

/// The server refused a new Checkout: the user already has a subscription
/// that is live or waiting for a payment.
class AlreadySubscribed implements Exception {
  const AlreadySubscribed();
}

enum PaywallAction { startTrial, subscribe, manage }

/// Why the extras are locked, which decides what the paywall offers. The
/// words for each reason live in the presentation layer.
enum PaywallReason {
  /// The user never subscribed: the 30-day trial is on offer.
  neverSubscribed(PaywallAction.startTrial),

  /// The subscription is paused in Stripe.
  paused(PaywallAction.manage),

  /// Stripe could not charge the card.
  paymentFailed(PaywallAction.manage),

  /// The subscription ended without ever getting past its trial.
  trialEnded(PaywallAction.subscribe),

  /// A paid subscription ended.
  subscriptionEnded(PaywallAction.subscribe);

  const PaywallReason(this.action);

  final PaywallAction action;
}

/// Why [subscription] gives no access; null means the user never
/// subscribed.
PaywallReason paywallReasonFor(Subscription? subscription) {
  if (subscription == null) return PaywallReason.neverSubscribed;
  return switch (subscription.status) {
    SubscriptionStatus.paused => PaywallReason.paused,
    SubscriptionStatus.pastDue ||
    SubscriptionStatus.unpaid ||
    SubscriptionStatus.incomplete => PaywallReason.paymentFailed,
    _ when _endedDuringTrial(subscription) => PaywallReason.trialEnded,
    _ => PaywallReason.subscriptionEnded,
  };
}

/// A subscription that never got past its trial: its last period ended
/// when the trial did.
bool _endedDuringTrial(Subscription subscription) {
  final trialEnd = subscription.trialEnd;
  if (trialEnd == null) return false;
  final periodEnd = subscription.currentPeriodEnd;
  return periodEnd == null || !periodEnd.isAfter(trialEnd);
}
