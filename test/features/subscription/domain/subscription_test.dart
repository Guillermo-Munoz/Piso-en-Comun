import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/features/subscription/domain/subscription.dart';
import 'package:piso_en_comun/features/subscription/presentation/subscription_texts.dart';

Subscription _sub(
  SubscriptionStatus status, {
  bool access = false,
  DateTime? trialEnd,
  DateTime? periodEnd,
}) => Subscription(
  hasAccess: access,
  status: status,
  trialEnd: trialEnd,
  currentPeriodEnd: periodEnd,
);

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  group('paywallFor', () {
    test('an account that never subscribed is offered the 30-day trial', () {
      final paywall = paywallFor(null);
      expect(paywall.title, 'Prueba los extras gratis');
      expect(paywall.body, contains('30 días'));
      expect(paywall.body, contains('1 € al mes'));
      expect(paywall.action, PaywallAction.startTrial);
      expect(paywall.actionLabel, 'Empezar la prueba gratis');
    });

    test('a trial canceled before paying says the trial has ended', () {
      final paywall = paywallFor(
        _sub(
          SubscriptionStatus.canceled,
          trialEnd: DateTime(2026, 12, 26),
          periodEnd: DateTime(2026, 12, 26),
        ),
      );
      expect(paywall.title, 'Tu prueba ha terminado');
      expect(paywall.action, PaywallAction.subscribe);
      expect(paywall.actionLabel, 'Suscribirme por 1 € al mes');
    });

    test('a paid subscription that ended says so', () {
      final paywall = paywallFor(
        _sub(
          SubscriptionStatus.canceled,
          trialEnd: DateTime(2026, 12, 26),
          periodEnd: DateTime(2027, 3, 26),
        ),
      );
      expect(paywall.title, 'Tu suscripción ha terminado');
      expect(paywall.action, PaywallAction.subscribe);
    });

    test('a paused subscription sends the user to the portal', () {
      final paywall = paywallFor(_sub(SubscriptionStatus.paused));
      expect(paywall.title, 'La suscripción está en pausa');
      expect(paywall.action, PaywallAction.manage);
      expect(paywall.actionLabel, 'Gestionar la suscripción');
    });

    test('a failed payment asks to update the card', () {
      for (final status in [
        SubscriptionStatus.pastDue,
        SubscriptionStatus.unpaid,
        SubscriptionStatus.incomplete,
      ]) {
        final paywall = paywallFor(_sub(status));
        expect(paywall.title, 'No se ha podido cobrar la suscripción');
        expect(paywall.action, PaywallAction.manage);
        expect(paywall.actionLabel, 'Actualizar la tarjeta');
      }
    });
  });

  group('subscriptionSummary', () {
    test('describes each state in words', () {
      expect(subscriptionSummary(null), 'Sin suscripción');
      expect(
        subscriptionSummary(
          _sub(
            SubscriptionStatus.trialing,
            access: true,
            trialEnd: DateTime(2026, 12, 26),
          ),
        ),
        'Prueba gratis hasta el 26 dic 2026',
      );
      expect(
        subscriptionSummary(
          _sub(
            SubscriptionStatus.active,
            access: true,
            periodEnd: DateTime(2027, 1, 26),
          ),
        ),
        'Activa · 1 € al mes, se renueva el 26 ene 2027',
      );
      expect(
        subscriptionSummary(_sub(SubscriptionStatus.canceled)),
        'Inactiva',
      );
    });
  });

  test('statuses are read as Stripe sends them', () {
    expect(SubscriptionStatus.parse('trialing'), SubscriptionStatus.trialing);
    expect(SubscriptionStatus.parse('past_due'), SubscriptionStatus.pastDue);
    expect(
      SubscriptionStatus.parse('incomplete_expired'),
      SubscriptionStatus.incompleteExpired,
    );
    expect(() => SubscriptionStatus.parse('free'), throwsArgumentError);
  });
}
