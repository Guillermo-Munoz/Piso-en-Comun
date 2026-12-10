import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n.dart';
import '../domain/auth_failure.dart';
import 'auth_messages.dart';
import 'auth_providers.dart';

/// "Continuar con Google": signs in, or creates the account the first time,
/// in two taps and without a confirmation email. Hidden in builds without a
/// Google client. On success the router leaves the screen by itself.
class GoogleSignInButton extends ConsumerStatefulWidget {
  const GoogleSignInButton({super.key, this.gapBelow = 0});

  /// Space under the button, gone with it when Google is not available.
  final double gapBelow;

  @override
  ConsumerState<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends ConsumerState<GoogleSignInButton> {
  bool _busy = false;

  Future<void> _signIn() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      // False means the user closed Google's picker: nothing to say.
      await ref.read(authRepositoryProvider).signInWithGoogle();
    } on AuthFailureException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(authFailureMessage(e.failure))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(googleSignInAvailableProvider)) {
      return const SizedBox.shrink();
    }
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: widget.gapBelow),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: _busy ? null : _signIn,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            backgroundColor: colors.surface,
            foregroundColor: colors.onSurface,
          ),
          icon: _busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const _GoogleMark(),
          label: Text(context.l10n.authContinueWithGoogle),
        ),
      ),
    );
  }
}

/// Google's "G" in its blue, drawn as text so no image asset is needed.
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: Text(
      'G',
      style: TextStyle(
        color: Color(0xFF4285F4),
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
