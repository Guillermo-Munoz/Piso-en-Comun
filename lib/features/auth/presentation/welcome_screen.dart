import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/adaptive_layout.dart';
import '../../../core/widgets/glow.dart';
import 'google_sign_in_button.dart';

const welcomeLightImage = 'assets/images/welcome_light.png';
const welcomeDarkImage = 'assets/images/welcome_dark.png';

/// The plain colour each illustration fades into at its bottom edge, so the
/// rest of the screen continues it without a seam.
const _lightGround = Color(0xFFEDE4FC);
const _darkGround = Color(0xFF120F1A);

/// The drawn scene's shape: the illustration is 848 x 1264 and the scene
/// takes its top 780 px; the rest is plain ground for the text.
const _sceneAspectRatio = 848 / 780;

/// First screen without a session: flatmates sticking notes on the fridge
/// door, the app's name and one action, "Inicio", that opens the login.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final image = dark ? welcomeDarkImage : welcomeLightImage;
    return Scaffold(
      backgroundColor: dark ? _darkGround : _lightGround,
      body: LayoutBuilder(
        builder: (context, constraints) =>
            windowSizeFor(constraints.maxWidth) == WindowSize.expanded
            ? _WideWelcome(image: image)
            : _NarrowWelcome(image: image),
      ),
    );
  }
}

/// A phone: the scene across the top, the name and the button below it.
class _NarrowWelcome extends StatelessWidget {
  const _NarrowWelcome({required this.image});

  final String image;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Full width from the top, behind the status bar; the plain lower
        // part of the picture leaves room for the name and the button.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Image.asset(
            image,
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
              child: ConstrainedBox(
                // A tablet keeps the button at a comfortable width.
                constraints: const BoxConstraints(maxWidth: 480),
                child: const _Intro(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A laptop: the whole scene in a card on the left, the name and a button
/// of normal width on the right.
class _WideWelcome extends StatelessWidget {
  const _WideWelcome({required this.image});

  final String image;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Padding(
            padding: const EdgeInsets.all(48),
            child: Row(
              children: [
                Expanded(
                  flex: 6,
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: _sceneAspectRatio,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: Image.asset(
                          image,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 64),
                Expanded(
                  flex: 5,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: const _Intro(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The app's name, what it is for and the way in.
class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    return Column(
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
    );
  }
}
