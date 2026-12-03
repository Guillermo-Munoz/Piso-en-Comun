import 'subscription.dart';

abstract interface class SubscriptionRepository {
  /// The signed-in user's subscription, or null if they never subscribed.
  Future<Subscription?> fetch();

  /// A Stripe Checkout page for the subscription. The server decides the
  /// price and whether the 30-day trial applies.
  Future<Uri> checkoutUrl();

  /// Stripe's customer portal, to cancel or change the card.
  Future<Uri> portalUrl();
}
