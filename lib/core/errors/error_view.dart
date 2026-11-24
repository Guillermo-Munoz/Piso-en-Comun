import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;

import '../../features/auth/presentation/auth_providers.dart';
import 'session_errors.dart';

const sessionExpiredMessage = 'Tu sesión ha caducado. Vuelve a iniciar sesión.';

String userMessageFor(Object error) {
  if (isSessionExpiredError(error)) return sessionExpiredMessage;
  if (error is http.ClientException) {
    return 'No hay conexión. Comprueba tu red y vuelve a intentarlo.';
  }
  return 'Algo ha fallado. Inténtalo de nuevo.';
}

/// Error state for a screen: explains what happened and offers the way out,
/// either retrying or, if the session expired, signing in again.
class ErrorView extends ConsumerWidget {
  const ErrorView({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expired = isSessionExpiredError(error);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(expired ? Icons.lock_clock : Icons.error_outline, size: 48),
            const SizedBox(height: 16),
            Text(userMessageFor(error), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            if (expired)
              FilledButton(
                onPressed: () async {
                  // The session is already invalid: go to login even if
                  // clearing it on the server fails.
                  try {
                    await ref.read(authControllerProvider).signOut();
                  } on Exception {
                    // Nothing else to do; the local session is unusable.
                  } finally {
                    if (context.mounted) context.go('/login?expired=1');
                  }
                },
                child: const Text('Volver a iniciar sesión'),
              )
            else
              FilledButton(onPressed: onRetry, child: const Text('Reintentar')),
          ],
        ),
      ),
    );
  }
}
