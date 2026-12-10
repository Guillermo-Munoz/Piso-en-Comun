import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/error_messages.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/glow.dart';
import '../../../l10n/l10n.dart';
import '../../documents/presentation/documents_providers.dart';
import '../domain/subscription.dart';
import 'subscription_providers.dart';
import 'subscription_texts.dart';

/// Shows [child] only while the user's trial or subscription is active;
/// otherwise a paywall that opens Stripe. The base features of the brief
/// never go through this gate.
class ExtrasGate extends ConsumerStatefulWidget {
  const ExtrasGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ExtrasGate> createState() => _ExtrasGateState();
}

class _ExtrasGateState extends ConsumerState<ExtrasGate> {
  // Coming back from Stripe in the browser: read the subscription again.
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

  @override
  Widget build(BuildContext context) {
    return AsyncContent(
      value: ref.watch(mySubscriptionProvider),
      onRetry: () => ref.invalidate(mySubscriptionProvider),
      builder: (subscription) => subscription?.hasAccess ?? false
          ? widget.child
          : _PaywallView(paywall: paywallFor(subscription, context.l10n)),
    );
  }
}

class _PaywallView extends ConsumerStatefulWidget {
  const _PaywallView({required this.paywall});

  final Paywall paywall;

  @override
  ConsumerState<_PaywallView> createState() => _PaywallViewState();
}

class _PaywallViewState extends ConsumerState<_PaywallView> {
  bool _opening = false;

  Future<void> _open() async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final repository = ref.read(subscriptionRepositoryProvider);
      final url = widget.paywall.action == PaywallAction.manage
          ? await repository.portalUrl()
          : await repository.checkoutUrl();
      await ref.read(urlOpenerProvider).open(url);
    } on AlreadySubscribed {
      // The subscription exists but this screen had not seen it yet.
      ref.invalidate(mySubscriptionProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.subscriptionAlreadySubscribed)),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(userMessageFor(error))));
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.workspace_premium_outlined, size: 56),
              const SizedBox(height: 16),
              Text(
                widget.paywall.title,
                style: textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(widget.paywall.body, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              GlowButton(
                onPressed: _opening ? null : _open,
                icon: Icons.open_in_new,
                label: widget.paywall.actionLabel,
              ),
              const SizedBox(height: 12),
              Text(
                context.l10n.subscriptionStripeNote,
                style: textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
