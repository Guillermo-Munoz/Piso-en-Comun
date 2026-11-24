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
    this.showInitial = true,
  });

  final Color color;
  final String name;
  final double size;

  /// False for a plain magnet holding a note, with no one behind it.
  final bool showInitial;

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
        child: !showInitial
            ? null
            : Text(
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
    final lift = ReStick.liftOf(context);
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
              color: Colors.black.withValues(alpha: 0.18 + 0.14 * lift),
              offset: Offset(0, 6 + 12 * lift),
              blurRadius: 14 + 18 * lift,
            ),
          ],
        ),
        child: note,
      ),
    );
  }
}

/// Plays the "re-stick" move whenever [trigger] changes: the object lifts
/// off the door (rises, grows, casts a deeper shadow) and presses back with
/// a small overshoot, so a change made by someone else is seen landing.
/// Static when animations are off.
class ReStick extends StatefulWidget {
  const ReStick({super.key, required this.trigger, required this.child});

  final Object? trigger;
  final Widget child;

  /// How far the nearest re-sticking object is lifted off the door, 0 to 1.
  /// Objects read it to deepen their own shadow while lifted.
  static double liftOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Lift>()?.value ?? 0;

  @override
  State<ReStick> createState() => _ReStickState();
}

class _ReStickState extends State<ReStick> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 760),
  );

  /// 0 on the door, 1 fully lifted; overshoots below 0 as it presses back.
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
    Tween(begin: 1.0, end: 1.06),
  );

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
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _lift,
      child: ScaleTransition(scale: _scale, child: widget.child),
      builder: (context, child) {
        final lift = _lift.value.clamp(0.0, 1.0);
        // The object itself deepens its shadow, so the shadow keeps the
        // object's own shape (tilted note, torn ticket).
        return _Lift(
          value: lift,
          child: lift == 0
              ? child!
              : Transform.translate(
                  offset: Offset(0, -10 * lift),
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
      curve: fridgeCurve,
      builder: (context, value, _) => Text(
        formatCents(value.round(), signed: signed),
        style: tabular,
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

/// Empty section: a blank note left on the door saying what is missing,
/// and the one action that fills it.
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
      padding: const EdgeInsets.fromLTRB(40, 56, 40, 32),
      children: [
        Entrance(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  PostItNote(
                    color: colors.secondaryContainer,
                    tilt: -2.4,
                    padding: const EdgeInsets.fromLTRB(22, 34, 22, 28),
                    child: Column(
                      children: [
                        Icon(icon, size: 36),
                        const SizedBox(height: 14),
                        Text(
                          message,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: fridgeInk,
                                fontFamily: displayFont,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: -14,
                    child: ExcludeSemantics(
                      child: Magnet(
                        color: FridgeColors.of(context).magnets.first,
                        name: '',
                        size: 30,
                        showInitial: false,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 32),
          Entrance(
            index: 2,
            child: Center(
              child: FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add),
                label: Text(actionLabel!),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// A till ticket: rounded top, torn zigzag bottom.
class TicketBorder extends ShapeBorder {
  const TicketBorder({this.tooth = 9, this.radius = 14});

  final double tooth;
  final double radius;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final path = Path()
      ..moveTo(rect.left, rect.top + radius)
      ..quadraticBezierTo(rect.left, rect.top, rect.left + radius, rect.top)
      ..lineTo(rect.right - radius, rect.top)
      ..quadraticBezierTo(rect.right, rect.top, rect.right, rect.top + radius)
      ..lineTo(rect.right, rect.bottom - tooth);
    final teeth = math.max(1, (rect.width / (tooth * 2)).floor());
    final step = rect.width / teeth;
    for (var i = teeth - 1; i >= 0; i--) {
      final x = rect.left + i * step;
      path
        ..lineTo(x + step / 2, rect.bottom)
        ..lineTo(x, rect.bottom - tooth);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => TicketBorder(tooth: tooth * t, radius: radius);
}

/// A slip of paper held on the door by its author's magnet: a torn till
/// ticket for an expense, a plain sheet for a document.
class PinnedSlip extends StatelessWidget {
  const PinnedSlip({
    super.key,
    required this.magnetColor,
    required this.author,
    required this.child,
    this.torn = false,
    this.onTap,
  });

  final Color magnetColor;

  /// Who put it there; names the magnet for screen readers.
  final String author;
  final Widget child;
  final bool torn;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: colors.surfaceContainer,
            elevation: 1.5,
            shadowColor: colors.shadow.withValues(alpha: 0.22),
            shape: torn
                ? const TicketBorder(tooth: 6, radius: 12)
                : RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: EdgeInsets.fromLTRB(14, 10, 4, torn ? 14 : 8),
                child: child,
              ),
            ),
          ),
          Positioned(
            left: -4,
            top: -10,
            child: ExcludeSemantics(
              child: Magnet(color: magnetColor, name: author, size: 26),
            ),
          ),
        ],
      ),
    );
  }
}
