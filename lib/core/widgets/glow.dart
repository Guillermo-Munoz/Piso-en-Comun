import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../money/money.dart';

/// Whether the system asked to remove animations.
bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Exponential ease-out used across the app.
const glowCurve = Cubic(0.16, 1, 0.3, 1);

/// The ground of every screen: a dark field lit from the top by the
/// palette's two glow colours.
class GlowBackdrop extends StatelessWidget {
  const GlowBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final glow = GlowColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(color: glow.backdrop),
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.5, -1.15),
                  radius: 1.1,
                  colors: [
                    glow.glowPrimary.withValues(alpha: dark ? 0.42 : 0.55),
                    glow.glowPrimary.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(1.05, -0.75),
                  radius: 0.85,
                  colors: [
                    glow.glowSecondary.withValues(alpha: dark ? 0.26 : 0.4),
                    glow.glowSecondary.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

/// A flatmate's colour as a small glowing sphere carrying their initial, or
/// their [photo] framed by a ring of that colour.
class MemberOrb extends StatelessWidget {
  const MemberOrb({
    super.key,
    required this.color,
    required this.name,
    this.size = 44,
    this.showInitial = true,
    this.photo,
  });

  final Color color;
  final String name;
  final double size;

  /// False for a plain orb with no one behind it.
  final bool showInitial;

  /// Shown inside the orb, clipped to a circle, in place of the initial.
  final Widget? photo;

  static String initialOf(String name) {
    final trimmed = name.trim();
    return trimmed.isEmpty ? '?' : trimmed.characters.first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: name,
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-0.35, -0.45),
            radius: 1,
            colors: [Color.lerp(color, Colors.white, 0.45)!, color],
          ),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.5),
              offset: Offset(0, size * 0.1),
              blurRadius: size * 0.22,
            ),
          ],
        ),
        child: photo != null
            ? Padding(
                // The member's colour stays as a ring around the photo.
                padding: EdgeInsets.all(size * 0.07),
                child: ClipOval(child: SizedBox.expand(child: photo)),
              )
            : !showInitial
            ? null
            : Text(
                initialOf(name),
                style: TextStyle(
                  fontFamily: appFont,
                  fontWeight: FontWeight.w600,
                  fontSize: size * 0.42,
                  height: 1,
                  color: Colors.white,
                  shadows: const [
                    Shadow(color: Color(0x40000000), blurRadius: 4),
                  ],
                ),
              ),
      ),
    );
  }
}

/// A glass tile washed with one colour from its top-left corner, for
/// content that has a kind (an agenda category, the next task).
class GlowTile extends StatelessWidget {
  const GlowTile({
    super.key,
    required this.color,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.fromLTRB(18, 18, 18, 18),
  });

  final Color color;
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final glow = GlowColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final lift = Bump.liftOf(context);
    final radius = BorderRadius.circular(22);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: (dark ? 0.16 : 0.14) + 0.3 * lift),
            offset: Offset(0, 10 + 8 * lift),
            blurRadius: 14 + 8 * lift,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: color.withValues(alpha: 0.38)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.alphaBlend(
                  color.withValues(alpha: dark ? 0.26 : 0.2),
                  glow.backdrop,
                ),
                Color.alphaBlend(glow.glassFill, glow.backdrop),
              ],
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Plays a short "bump" whenever [trigger] changes: the object rises,
/// grows a little and glows brighter, then settles back with a small
/// overshoot, so a change made by someone else is seen landing. Static
/// when animations are off.
class Bump extends StatefulWidget {
  const Bump({super.key, required this.trigger, required this.child});

  final Object? trigger;
  final Widget child;

  /// How far the nearest bumping object is lifted, 0 to 1. Objects read it
  /// to brighten their own glow while lifted.
  static double liftOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Lift>()?.value ?? 0;

  @override
  State<Bump> createState() => _BumpState();
}

class _BumpState extends State<Bump> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 760),
  );

  /// 0 at rest, 1 fully lifted; overshoots below 0 as it settles.
  late final Animation<double> _lift = TweenSequence([
    TweenSequenceItem(
      tween: Tween(
        begin: 0.0,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 30,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 0.0,
      ).chain(CurveTween(curve: Curves.elasticOut)),
      weight: 70,
    ),
  ]).animate(_controller);

  late final Animation<double> _scale = _lift.drive(
    Tween(begin: 1.0, end: 1.04),
  );

  @override
  void didUpdateWidget(Bump oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger != widget.trigger && !reduceMotion(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _lift,
      child: ScaleTransition(scale: _scale, child: widget.child),
      builder: (context, child) {
        final lift = _lift.value.clamp(0.0, 1.0);
        return _Lift(
          value: lift,
          child: lift == 0
              ? child!
              : Transform.translate(
                  offset: Offset(0, -8 * lift),
                  child: child,
                ),
        );
      },
    );
  }
}

class _Lift extends InheritedWidget {
  const _Lift({required this.value, required super.child});

  final double value;

  @override
  bool updateShouldNotify(_Lift old) => old.value != value;
}

/// An amount that counts to its new value instead of jumping.
class AnimatedMoney extends StatelessWidget {
  const AnimatedMoney({
    super.key,
    required this.cents,
    this.style,
    this.signed = false,
  });

  final int cents;
  final TextStyle? style;
  final bool signed;

  @override
  Widget build(BuildContext context) {
    final text = formatCents(cents, signed: signed);
    // Tabular digits on both paths, so the width never jumps.
    final tabular = (style ?? const TextStyle()).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    if (reduceMotion(context)) return Text(text, style: tabular);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: cents.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: glowCurve,
      builder: (context, value, _) => Text(
        formatCents(value.round(), signed: signed),
        style: tabular,
        semanticsLabel: text,
      ),
    );
  }
}

/// Fades and lifts its child into place once, [index] steps after the
/// first one, so a list settles in instead of popping in.
class Entrance extends StatefulWidget {
  const Entrance({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  static const _motionMs = 560;

  // The stagger is part of the controller's own timeline (no timers), so
  // the entrance finishes with the frame clock, tests included.
  late final int _delayMs = 50 * math.min(widget.index, 8);
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _delayMs + _motionMs),
  );
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: _controller,
    curve: Interval(_delayMs / (_delayMs + _motionMs), 1, curve: glowCurve),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    if (reduceMotion(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curved,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.16),
          end: Offset.zero,
        ).animate(_curved),
        child: widget.child,
      ),
    );
  }
}

/// A sphere of light in the palette's gradient: the brand mark on the
/// login and the illustration of empty sections. With [spin] it swirls in
/// once when it appears.
class GlowOrb extends StatefulWidget {
  const GlowOrb({super.key, this.size = 120, this.icon, this.spin = false});

  final double size;

  /// Drawn at the orb's centre, if any.
  final IconData? icon;
  final bool spin;

  @override
  State<GlowOrb> createState() => _GlowOrbState();
}

class _GlowOrbState extends State<GlowOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
    value: 1,
  );
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: _controller,
    curve: glowCurve,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.spin && !_played && !reduceMotion(context)) {
      _played = true;
      _controller.forward(from: 0);
    }
  }

  /// The swirl plays once, the first time the orb appears.
  bool _played = false;

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = GlowColors.of(context).accent;
    final size = widget.size;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _curved,
        builder: (context, child) {
          final t = _curved.value;
          return Transform.scale(
            scale: 0.6 + 0.4 * t,
            child: Opacity(
              opacity: t.clamp(0.0, 1.0),
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: SweepGradient(
                    transform: GradientRotation(-math.pi * 1.5 * (1 - t)),
                    colors: [...accent, accent.first],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accent[1].withValues(alpha: 0.55),
                      blurRadius: size * 0.25,
                      offset: Offset(0, size * 0.08),
                    ),
                    BoxShadow(
                      color: accent.last.withValues(alpha: 0.3),
                      blurRadius: size * 0.45,
                    ),
                  ],
                ),
                child: child,
              ),
            ),
          );
        },
        // A specular highlight makes the disc read as a sphere.
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-0.35, -0.45),
              radius: 0.85,
              colors: [
                Colors.white.withValues(alpha: 0.7),
                Colors.white.withValues(alpha: 0.08),
                Colors.black.withValues(alpha: 0.18),
              ],
              stops: const [0, 0.5, 1],
            ),
          ),
          child: widget.icon == null
              ? null
              : Center(
                  child: Icon(
                    widget.icon,
                    size: size * 0.38,
                    color: Colors.white,
                  ),
                ),
        ),
      ),
    );
  }
}

/// Empty section: a glowing orb, what is missing, and optionally the one
/// action that fills it.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // A scrollable empty state keeps pull-to-refresh working.
    return ListView(
      padding: const EdgeInsets.fromLTRB(40, 72, 40, 32),
      children: [
        Entrance(
          child: Column(
            children: [
              GlowOrb(size: 96, icon: icon),
              const SizedBox(height: 32),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 32),
          Entrance(
            index: 2,
            child: Center(
              child: GlowButton(
                onPressed: onAction,
                icon: Icons.add,
                label: actionLabel!,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// A row of content held by its author: a glass card with the author's
/// orb at its leading edge.
class AuthorRow extends StatelessWidget {
  const AuthorRow({
    super.key,
    required this.memberColor,
    required this.author,
    required this.child,
    this.onTap,
    this.orb,
  });

  final Color memberColor;

  /// Who added it; names the orb for screen readers.
  final String author;
  final Widget child;
  final VoidCallback? onTap;

  /// Replaces the author's plain orb, for one that shows their photo.
  final Widget? orb;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
          child: Row(
            children: [
              orb ?? MemberOrb(color: memberColor, name: author, size: 30),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

/// The primary action as a glowing gradient pill. Used as the screen's
/// floating action and wherever one action leads.
class GlowButton extends StatelessWidget {
  const GlowButton({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.label,
  });

  final VoidCallback? onPressed;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final accent = GlowColors.of(context).accent;
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      // Excluding the children drops the InkWell's tap action, so the node
      // must carry it itself or screen readers cannot press the button.
      onTap: onPressed,
      excludeSemantics: true,
      child: AnimatedOpacity(
        opacity: enabled ? 1 : 0.5,
        duration: const Duration(milliseconds: 200),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            gradient: LinearGradient(colors: accent),
            boxShadow: [
              BoxShadow(
                color: accent[1].withValues(alpha: 0.5),
                offset: const Offset(0, 10),
                blurRadius: 14,
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onPressed,
              customBorder: const StadiumBorder(),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 24, 16),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: Colors.white),
                    const SizedBox(width: 10),
                    // A long label wraps instead of overflowing narrow screens.
                    Flexible(
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontFamily: appFont,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The hero surface: a card filled with the palette's gradient, lit by a
/// soft highlight and casting a coloured glow.
class GradientCard extends StatelessWidget {
  const GradientCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.fromLTRB(24, 24, 24, 24),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final accent = GlowColors.of(context).accent;
    final lift = Bump.liftOf(context);
    final radius = BorderRadius.circular(28);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: accent[1].withValues(alpha: 0.42 + 0.25 * lift),
            offset: Offset(0, 18 + 6 * lift),
            blurRadius: 22 + 10 * lift,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Material(
          type: MaterialType.transparency,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: accent,
              ),
            ),
            child: Stack(
              children: [
                // Light falling on the card from its top-left corner.
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(-0.8, -1),
                        radius: 1.3,
                        colors: [
                          Colors.white.withValues(alpha: 0.32),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: padding,
                    child: DefaultTextStyle.merge(
                      style: const TextStyle(color: Colors.white),
                      child: IconTheme.merge(
                        data: const IconThemeData(color: Colors.white),
                        child: child,
                      ),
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
