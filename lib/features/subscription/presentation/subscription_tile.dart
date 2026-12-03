import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/error_messages.dart';
import '../../documents/presentation/documents_providers.dart';
import '../domain/subscription.dart';
import 'subscription_providers.dart';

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

  Future<void> _manage() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final url = await ref.read(subscriptionRepositoryProvider).portalUrl();
      await ref.read(urlOpenerProvider).open(url);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(userMessageFor(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mySubscriptionProvider);
    if (state is! AsyncData<Subscription?>) return const SizedBox.shrink();
    final subscription = state.value;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.workspace_premium_outlined),
      title: const Text('Extras'),
      subtitle: Text(subscriptionSummary(subscription)),
      trailing: subscription == null
          ? null
          : TextButton(onPressed: _manage, child: const Text('Gestionar')),
    );
  }
}
