import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:piso_en_comun/features/subscription/domain/subscription.dart';
import 'package:piso_en_comun/features/subscription/presentation/subscription_texts.dart';

void main() {
  setUpAll(() => initializeDateFormatting());
  setUp(() => Intl.defaultLocale = 'en');
  tearDown(() => Intl.defaultLocale = null);

  test('the paywall speaks English', () {
    final paywall = paywallFor(null);
    expect(paywall.title, 'Try the extras for free');
    expect(paywall.actionLabel, 'Start the free trial');
    expect(paywall.action, PaywallAction.startTrial);
  });

  test('the summary speaks English with English dates', () {
    expect(subscriptionSummary(null), 'No subscription');
    expect(
      subscriptionSummary(
        const Subscription(
          hasAccess: true,
          status: SubscriptionStatus.active,
        ).withPeriodEnd(DateTime(2027, 1, 26)),
      ),
      'Active · €1 a month, renews on Jan 26, 2027',
    );
  });
}

extension on Subscription {
  Subscription withPeriodEnd(DateTime end) => Subscription(
    hasAccess: hasAccess,
    status: status,
    trialEnd: trialEnd,
    currentPeriodEnd: end,
  );
}
