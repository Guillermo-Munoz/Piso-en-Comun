/// Premium subscription: a 30-day trial, then 1 € per month, unlocking only
/// the extras. Whether the user has access is decided by Supabase
/// (`public.my_subscription()`); this file only turns that state into words.
library;

import '../../../core/formatting/dates.dart';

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

/// What the extras show instead of their content when there is no access.
class Paywall {
  const Paywall({
    required this.title,
    required this.body,
    required this.action,
    required this.actionLabel,
  });

  final String title;
  final String body;
  final PaywallAction action;
  final String actionLabel;
}

const _subscribeBody =
    'Suscríbete por 1 € al mes para seguir usando los extras. '
    'Puedes cancelar cuando quieras.';

/// The paywall for [subscription]; null means the user never subscribed.
Paywall paywallFor(Subscription? subscription) {
  if (subscription == null) {
    return const Paywall(
      title: 'Prueba los extras gratis',
      body:
          'Los extras, como el cierre del periodo, son gratis durante 30 días. '
          'Después cuestan 1 € al mes y puedes cancelar cuando quieras.',
      action: PaywallAction.startTrial,
      actionLabel: 'Empezar la prueba gratis',
    );
  }
  switch (subscription.status) {
    case SubscriptionStatus.paused:
      return const Paywall(
        title: 'La suscripción está en pausa',
        body: 'Reanúdala en Stripe para volver a usar los extras.',
        action: PaywallAction.manage,
        actionLabel: 'Gestionar la suscripción',
      );
    case SubscriptionStatus.pastDue ||
        SubscriptionStatus.unpaid ||
        SubscriptionStatus.incomplete:
      return const Paywall(
        title: 'No se ha podido cobrar la suscripción',
        body: 'Actualiza la tarjeta para volver a usar los extras.',
        action: PaywallAction.manage,
        actionLabel: 'Actualizar la tarjeta',
      );
    default:
      return Paywall(
        title: _endedDuringTrial(subscription)
            ? 'Tu prueba ha terminado'
            : 'Tu suscripción ha terminado',
        body: _subscribeBody,
        action: PaywallAction.subscribe,
        actionLabel: 'Suscribirme por 1 € al mes',
      );
  }
}

/// A subscription that never got past its trial: its last period ended
/// when the trial did.
bool _endedDuringTrial(Subscription subscription) {
  final trialEnd = subscription.trialEnd;
  if (trialEnd == null) return false;
  final periodEnd = subscription.currentPeriodEnd;
  return periodEnd == null || !periodEnd.isAfter(trialEnd);
}

/// One line for the profile screen.
String subscriptionSummary(Subscription? subscription) {
  if (subscription == null) return 'Sin suscripción';
  if (!subscription.hasAccess) return 'Inactiva';
  return switch (subscription.status) {
    SubscriptionStatus.trialing when subscription.trialEnd != null =>
      'Prueba gratis hasta el ${formatDate(subscription.trialEnd!)}',
    SubscriptionStatus.active when subscription.currentPeriodEnd != null =>
      'Activa · 1 € al mes, se renueva el '
          '${formatDate(subscription.currentPeriodEnd!)}',
    _ => 'Activa',
  };
}
