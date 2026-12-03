import 'package:piso_en_comun/features/documents/domain/documents_repository.dart';
import 'package:piso_en_comun/features/subscription/domain/subscription.dart';
import 'package:piso_en_comun/features/subscription/domain/subscription_repository.dart';

/// In-memory [SubscriptionRepository]; [subscription] null means the user
/// never subscribed.
class FakeSubscriptionRepository implements SubscriptionRepository {
  FakeSubscriptionRepository([this.subscription]);

  Subscription? subscription;
  Object? fetchError;
  Object? checkoutError;
  int checkoutCalls = 0;
  int portalCalls = 0;

  static final checkout = Uri.parse('https://checkout.stripe.test/session');
  static final portal = Uri.parse('https://billing.stripe.test/portal');

  @override
  Future<Subscription?> fetch() async {
    if (fetchError case final error?) throw error;
    return subscription;
  }

  @override
  Future<Uri> checkoutUrl() async {
    checkoutCalls++;
    if (checkoutError case final error?) throw error;
    return checkout;
  }

  @override
  Future<Uri> portalUrl() async {
    portalCalls++;
    return portal;
  }
}

/// A subscription in its trial: access to the extras.
const trialing = Subscription(
  hasAccess: true,
  status: SubscriptionStatus.trialing,
);

/// Records the URLs the app asks to open.
class RecordingUrlOpener implements UrlOpener {
  final opened = <Uri>[];

  @override
  Future<void> open(Uri url) async => opened.add(url);
}
