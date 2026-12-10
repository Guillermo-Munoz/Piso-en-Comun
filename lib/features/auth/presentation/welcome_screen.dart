import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/language_sheet.dart';
import '../../../core/layout/adaptive_layout.dart';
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    final image = dark ? welcomeDarkImage : welcomeLightImage;
    return Scaffold(
      backgroundColor: dark ? _darkGround : _lightGround,
      body: Stack(
        children: [
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) =>
                  windowSizeFor(constraints.maxWidth) == WindowSize.expanded
                  ? _WideWelcome(image: image)
                  : _NarrowWelcome(image: image),
            ),
          ),
          // Picking a language comes before anything else is read.
          const SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: EdgeInsets.all(8),
                child: LanguageButton(),
              ),
            ),
          ),
        ],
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

/// A laptop: the scene fills the left side, top to bottom, and fades out
/// towards the centre; the name and a button of normal width on the right.
class _WideWelcome extends StatelessWidget {
  const _WideWelcome({required this.image});

  final String image;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 11,
          child: ShaderMask(
            // Fully drawn on the left, gone into the ground at its right
            // edge, so the two halves meet without a seam.
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Colors.white, Colors.white, Colors.transparent],
              stops: [0, 0.75, 1],
            ).createShader(bounds),
            blendMode: BlendMode.dstIn,
            child: Image.asset(
              image,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              excludeFromSemantics: true,
            ),
          ),
        ),
        Expanded(
          flex: 9,
          child: SafeArea(
            left: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 48),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: const _Intro(),
                ),
              ),
            ),
          ),
        ),
      ],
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
