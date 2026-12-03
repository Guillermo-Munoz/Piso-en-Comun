import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

/// Delays between automatic retries while a screen's data keeps failing:
/// 3, 6, 12 and 24 seconds, then every 30 seconds.
const connectionRetryDelays = [
  Duration(seconds: 3),
  Duration(seconds: 6),
  Duration(seconds: 12),
  Duration(seconds: 24),
  Duration(seconds: 30),
];

/// Keeps one screen's data in step with the connection.
///
/// Wrap the screen (or its body) and pass the provider whose error the
/// screen shows, plus how to reload it:
///
/// ```dart
/// ConnectionRecovery(
///   provider: myFlatsProvider,
///   onReload: () => ref.invalidate(myFlatsProvider),
///   recoveredMessage: 'Conexión recuperada: pisos actualizados.',
///   child: ...,
/// )
/// ```
///
/// While [provider] is in an error state (with or without earlier data) it
/// calls [onReload] on its own after [connectionRetryDelays], backing off
/// while the error persists. No timer runs while there is no error.
///
/// When the data loads again after an error, however it was reloaded, it
/// shows [recoveredMessage] in a SnackBar. The first load and ordinary
/// refreshes show nothing.
///
/// Returning to the app calls [onReload], so changes made meanwhile appear.
class ConnectionRecovery extends ConsumerStatefulWidget {
  const ConnectionRecovery({
    super.key,
    required this.provider,
    required this.onReload,
    required this.recoveredMessage,
    required this.child,
  });

  final ProviderListenable<AsyncValue<Object?>> provider;
  final VoidCallback onReload;
  final String recoveredMessage;
  final Widget child;

  @override
  ConsumerState<ConnectionRecovery> createState() => _ConnectionRecoveryState();
}

class _ConnectionRecoveryState extends ConsumerState<ConnectionRecovery> {
  late final AppLifecycleListener _lifecycle;
  ProviderSubscription<AsyncValue<Object?>>? _subscription;
  Timer? _retry;
  int _attempt = 0;

  /// Whether the last settled state was an error, so the next data is a
  /// recovery.
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    // Back in the app: whatever changed meanwhile is read again.
    _lifecycle = AppLifecycleListener(onResume: () => widget.onReload());
    _listen();
  }

  @override
  void didUpdateWidget(ConnectionRecovery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.provider != widget.provider) {
      _subscription?.close();
      _cancelRetry();
      _attempt = 0;
      _failed = false;
      _listen();
    }
  }

  @override
  void dispose() {
    _cancelRetry();
    _subscription?.close();
    _lifecycle.dispose();
    super.dispose();
  }

  void _listen() {
    _subscription = ref.listenManual<AsyncValue<Object?>>(
      widget.provider,
      (_, next) => _onChange(next),
      fireImmediately: true,
    );
  }

  void _onChange(AsyncValue<Object?> value) {
    // Any reload in progress, manual or automatic, replaces a pending retry.
    _cancelRetry();
    if (value.isLoading) return;
    if (value.hasError) {
      _failed = true;
      _scheduleRetry();
      return;
    }
    _attempt = 0;
    if (_failed) {
      _failed = false;
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text(widget.recoveredMessage)));
    }
  }

  void _scheduleRetry() {
    final delay =
        connectionRetryDelays[_attempt.clamp(
          0,
          connectionRetryDelays.length - 1,
        )];
    _attempt++;
    _retry = Timer(delay, () {
      _retry = null;
      if (mounted) widget.onReload();
    });
  }

  void _cancelRetry() {
    _retry?.cancel();
    _retry = null;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
