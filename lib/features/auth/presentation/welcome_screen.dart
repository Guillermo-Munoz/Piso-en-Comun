import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/glow.dart';
import 'google_sign_in_button.dart';

const welcomeLightImage = 'assets/images/welcome_light.png';
const welcomeDarkImage = 'assets/images/welcome_dark.png';

/// The plain colour each illustration fades into at its bottom edge, so the
/// rest of the screen continues it without a seam.
const _lightGround = Color(0xFFEDE4FC);
const _darkGround = Color(0xFF120F1A);

/// First screen without a session: flatmates sticking notes on the fridge
/// door, the app's name and one action, "Inicio", that opens the login.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final textTheme = theme.textTheme;
    return Scaffold(
      backgroundColor: dark ? _darkGround : _lightGround,
      body: Stack(
        children: [
          // Full width from the top, behind the status bar; the plain lower
          // part of the picture leaves room for the name and the button.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Image.asset(
              dark ? welcomeDarkImage : welcomeLightImage,
              fit: BoxFit.fitWidth,
              alignment: Alignment.topCenter,
              excludeFromSemantics: true,
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Piso en Común',
                      style: textTheme.displaySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'La agenda, los gastos y los documentos del piso, '
                      'en un solo sitio.',
                      style: textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 28),
                    const GoogleSignInButton(gapBelow: 12),
                    SizedBox(
                      width: double.infinity,
                      child: GlowButton(
                        onPressed: () => context.push('/login'),
                        icon: Icons.arrow_forward,
                        label: 'Inicio',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
