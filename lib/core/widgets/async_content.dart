import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../errors/error_view.dart';

/// Shows an [AsyncValue] with its loading and error states. When a reload
/// fails but earlier data exists, the data stays on screen under a
/// [StaleDataBanner], so a failure is never hidden behind stale content.
class AsyncContent<T> extends StatelessWidget {
  const AsyncContent({
    super.key,
    required this.value,
    required this.onRetry,
    required this.builder,
  });

  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) {
    if (value.hasValue) {
      final content = builder(value.requireValue);
      final error = staleError(value);
      if (error == null) return content;
      return Column(
        children: [
          StaleDataBanner(error: error, onRetry: onRetry),
          Expanded(child: content),
        ],
      );
    }
    if (value case AsyncError(:final error)) {
      return ErrorView(error: error, onRetry: onRetry);
    }
    return const Center(child: CircularProgressIndicator());
  }
}

/// The error of a failed reload that still has earlier data, or null.
Object? staleError(AsyncValue<Object?> value) =>
    value.hasValue && value.hasError && !value.isLoading ? value.error : null;

class StaleDataBanner extends StatelessWidget {
  const StaleDataBanner({
    super.key,
    required this.error,
    required this.onRetry,
  });

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.errorContainer,
      child: Semantics(
        liveRegion: true,
        child: ListTile(
          leading: Icon(Icons.sync_problem, color: colors.onErrorContainer),
          title: Text(
            context.l10n.coreRefreshFailed(userMessageFor(error)),
            style: TextStyle(color: colors.onErrorContainer),
          ),
          trailing: TextButton(
            onPressed: onRetry,
            child: Text(context.l10n.coreRetry),
          ),
        ),
      ),
    );
  }
}
