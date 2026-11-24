import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../money/money.dart';

/// Whether the system asked to remove animations.
bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Exponential ease-out used across the app.
const fridgeCurve = Cubic(0.16, 1, 0.3, 1);

/// A glossy fridge magnet carrying a flatmate's initial.
class Magnet extends StatelessWidget {
  const Magnet({
    super.key,
    required this.color,
    required this.name,
    this.size = 44,
  });

  final Color color;
  final String name;
  final double size;

  static String initialOf(String name) {
    final trimmed = name.trim();
    return trimmed.isEmpty ? '?' : trimmed.characters.first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final onColor =
        ThemeData.estimateBrightnessForColor(color) == Brightness.dark
        ? Colors.white
        : fridgeInk;
    return Semantics(
      label: name,
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          // The specular highlight of a domed plastic magnet.
          gradient: RadialGradient(
            center: const Alignment(-0.35, -0.45),
            radius: 0.95,
            colors: [Color.lerp(color, Colors.white, 0.35)!, color],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              offset: Offset(0, size * 0.08),
              blurRadius: size * 0.18,
            ),
          ],
        ),
        child: Text(
          initialOf(name),
          style: TextStyle(
            fontFamily: displayFont,
            fontWeight: FontWeight.w800,
            fontSize: size * 0.42,
            height: 1,
            color: onColor,
          ),
        ),
      ),
    );
  }
}

/// A sticky note on the door, tilted the way a hand leaves it.
class PostItNote extends StatelessWidget {
  const PostItNote({
    super.key,
    required this.color,
    required this.child,
    this.tilt = -1.5,
    this.onTap,
    this.padding = const EdgeInsets.fromLTRB(18, 20, 18, 18),
  });

  final Color color;
  final Widget child;

  /// Rotation in degrees.
  final double tilt;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final note = Material(
      color: color,
      elevation: 0,
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(3),
        topRight: Radius.circular(3),
        bottomLeft: Radius.circular(3),
        bottomRight: Radius.circular(18),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: fridgeInk),
          child: IconTheme.merge(
            data: const IconThemeData(color: fridgeInk),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
    return Transform.rotate(
      angle: tilt * math.pi / 180,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.only(
            bottomRight: Radius.circular(18),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              offset: const Offset(0, 6),
              blurRadius: 14,
            ),
          ],
        ),
        child: note,
      ),
    );
  }
}

/// Plays the "re-stick" move whenever [trigger] changes: the object lifts
/// off the door and presses back with a small overshoot, so a change made
/// by someone else is seen landing. Static when animations are off.
class ReStick extends StatefulWidget {
  const ReStick({super.key, required this.trigger, required this.child});

  final Object? trigger;
  final Widget child;

  @override
  State<ReStick> createState() => _ReStickState();
}

class _ReStickState extends State<ReStick> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  late final Animation<double> _scale = TweenSequence([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.06,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 30,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.06,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.elasticOut)),
      weight: 70,
    ),
  ]).animate(_controller);

  @override
  void didUpdateWidget(ReStick oldWidget) {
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
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale, child: widget.child);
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
    if (reduceMotion(context)) return Text(text, style: style);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: cents.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: fridgeCurve,
      builder: (context, value, _) => Text(
        formatCents(value.round(), signed: signed),
        style: style?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        semanticsLabel: text,
      ),
    );
  }
}

/// Fades and lifts its child into place once, [index] steps after the
/// first one, so a list settles onto the door instead of popping in.
class Entrance extends StatefulWidget {
  const Entrance({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  static const _motionMs = 520;

  // The stagger is part of the controller's own timeline (no timers), so
  // the entrance finishes with the frame clock, tests included.
  late final int _delayMs = 45 * math.min(widget.index, 8);
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _delayMs + _motionMs),
  );
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: _controller,
    curve: Interval(_delayMs / (_delayMs + _motionMs), 1, curve: fridgeCurve),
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
    final curved = _curved;
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.18),
          end: Offset.zero,
        ).animate(curved),
        child: widget.child,
      ),
    );
  }
}

/// Empty section: what is missing and the one action that fills it.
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
    final colors = Theme.of(context).colorScheme;
    // A scrollable empty state keeps pull-to-refresh working.
    return ListView(
      padding: const EdgeInsets.fromLTRB(32, 64, 32, 32),
      children: [
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: colors.secondaryContainer,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Icon(icon, size: 44, color: colors.onSecondaryContainer),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 20),
          Center(
            child: FilledButton.tonalIcon(
              onPressed: onAction,
              icon: const Icon(Icons.add),
              label: Text(actionLabel!),
            ),
          ),
        ],
      ],
    );
  }
}
