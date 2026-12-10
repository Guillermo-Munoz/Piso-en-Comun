import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/error_messages.dart';
import '../../../l10n/l10n.dart';
import '../../documents/presentation/documents_providers.dart';
import '../domain/subscription.dart';
import 'subscription_providers.dart';
import 'subscription_texts.dart';

/// "Extras" row of the profile: the subscription state and, once the user
/// has one, a link to Stripe's portal to cancel or change the card. While
/// loading or on error it shows nothing, so the profile never depends on it.
class SubscriptionTile extends ConsumerStatefulWidget {
  const SubscriptionTile({super.key});

  @override
  ConsumerState<SubscriptionTile> createState() => _SubscriptionTileState();
}

class _SubscriptionTileState extends ConsumerState<SubscriptionTile> {
  // Coming back from the portal in the browser: read the state again.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(mySubscriptionProvider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  bool _opening = false;

  /// Opens Stripe: the portal for a live subscription, otherwise the same
  /// Checkout the extras' paywall opens (the trial for a first-time user).
  Future<void> _open(PaywallAction action) async {
    if (_opening) return;
    setState(() => _opening = true);
    final messenger = ScaffoldMessenger.of(context);
    final alreadySubscribed = context.l10n.subscriptionAlreadySubscribed;
    try {
      final repository = ref.read(subscriptionRepositoryProvider);
      final url = action == PaywallAction.manage
          ? await repository.portalUrl()
          : await repository.checkoutUrl();
      await ref.read(urlOpenerProvider).open(url);
    } on AlreadySubscribed {
      ref.invalidate(mySubscriptionProvider);
      messenger.showSnackBar(SnackBar(content: Text(alreadySubscribed)));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(userMessageFor(error))));
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(mySubscriptionProvider);
    if (state is! AsyncData<Subscription?>) return const SizedBox.shrink();
    final subscription = state.value;
    // With access the user manages the subscription; without it, the row
    // offers what the extras' paywall would (start the trial, subscribe
    // again or fix the card), so the extras can be unlocked from here.
    final action = subscription != null && subscription.hasAccess
        ? PaywallAction.manage
        : paywallReasonFor(subscription).action;
    final label = switch (action) {
      PaywallAction.startTrial => l10n.subscriptionTryFree,
      PaywallAction.subscribe => l10n.subscriptionSubscribe,
      PaywallAction.manage => l10n.subscriptionManage,
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.workspace_premium_outlined),
      title: Text(l10n.subscriptionTileTitle),
      subtitle: Text(subscriptionSummary(subscription, l10n)),
      trailing: TextButton(
        onPressed: _opening ? null : () => _open(action),
        child: Text(label),
      ),
    );
  }
}
