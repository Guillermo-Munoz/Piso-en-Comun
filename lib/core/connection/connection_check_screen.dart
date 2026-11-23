import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../config/env.dart';

/// Pings the Supabase Auth health endpoint to prove the app reaches the
/// configured project. Temporary home screen until phase 2 adds login.
final supabaseHealthProvider = FutureProvider.autoDispose<bool>((ref) async {
  final env = Env.fromEnvironment();
  final response = await http
      .get(
        Uri.parse('${env.supabaseUrl}/auth/v1/health'),
        headers: {'apikey': env.supabasePublishableKey},
      )
      .timeout(const Duration(seconds: 5));
  return response.statusCode == 200;
});

class ConnectionCheckScreen extends ConsumerWidget {
  const ConnectionCheckScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final health = ref.watch(supabaseHealthProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Piso en Común')),
      body: Center(
        child: health.when(
          loading: () => const CircularProgressIndicator(),
          error: (error, _) => _Status(
            icon: Icons.cloud_off,
            message: 'No se pudo conectar con Supabase.\n$error',
            onRetry: () => ref.invalidate(supabaseHealthProvider),
          ),
          data: (ok) => ok
              ? const _Status(
                  icon: Icons.cloud_done,
                  message: 'Conectado a Supabase',
                )
              : _Status(
                  icon: Icons.cloud_off,
                  message: 'Supabase respondió con un error.',
                  onRetry: () => ref.invalidate(supabaseHealthProvider),
                ),
        ),
      ),
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.icon, required this.message, this.onRetry});

  final IconData icon;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Reintentar')),
          ],
        ],
      ),
    );
  }
}
