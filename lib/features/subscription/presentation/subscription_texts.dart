/// The subscription's state in words, in the app's language.
library;

import '../../../core/formatting/dates.dart';
import '../../../l10n/l10n.dart';
import '../domain/subscription.dart';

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

/// The paywall for [subscription]; null means the user never subscribed.
Paywall paywallFor(Subscription? subscription, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  final reason = paywallReasonFor(subscription);
  final (title, body, actionLabel) = switch (reason) {
    PaywallReason.neverSubscribed => (
      t.subscriptionTrialTitle,
      t.subscriptionTrialBody,
      t.subscriptionTrialAction,
    ),
    PaywallReason.paused => (
      t.subscriptionPausedTitle,
      t.subscriptionPausedBody,
      t.subscriptionPausedAction,
    ),
    PaywallReason.paymentFailed => (
      t.subscriptionPaymentFailedTitle,
      t.subscriptionPaymentFailedBody,
      t.subscriptionPaymentFailedAction,
    ),
    PaywallReason.trialEnded => (
      t.subscriptionTrialEndedTitle,
      t.subscriptionSubscribeBody,
      t.subscriptionSubscribeAction,
    ),
    PaywallReason.subscriptionEnded => (
      t.subscriptionEndedTitle,
      t.subscriptionSubscribeBody,
      t.subscriptionSubscribeAction,
    ),
  };
  return Paywall(
    title: title,
    body: body,
    action: reason.action,
    actionLabel: actionLabel,
  );
}

/// One line for the profile screen.
String subscriptionSummary(
  Subscription? subscription, [
  AppLocalizations? l10n,
]) {
  final t = l10n ?? currentL10n;
  if (subscription == null) return t.subscriptionSummaryNone;
  if (!subscription.hasAccess) return t.subscriptionSummaryInactive;
  return switch (subscription.status) {
    SubscriptionStatus.trialing when subscription.trialEnd != null =>
      t.subscriptionSummaryTrial(formatDate(subscription.trialEnd!)),
    SubscriptionStatus.active when subscription.currentPeriodEnd != null =>
      t.subscriptionSummaryRenews(formatDate(subscription.currentPeriodEnd!)),
    _ => t.subscriptionSummaryActive,
  };
}
