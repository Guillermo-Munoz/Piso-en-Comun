import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../core/widgets/glow.dart';
import 'theme.dart';

/// Ground of the native Android splash on a light phone: `splash_background`
/// in android/app/src/main/res/values/colors.xml.
const splashGroundLight = Color(0xFFF3F5F8);

/// Ground of the native Android splash on a dark phone: `splash_background`
/// in android/app/src/main/res/values-night/colors.xml.
const splashGroundDark = Color(0xFF131926);

/// The opening runs on one timeline; each step below is a slice of it, in
/// milliseconds of its 1300.
const _length = Duration(milliseconds: 1300);

/// With animations removed, the native splash only cross-fades into the app.
const _stillLength = Duration(milliseconds: 250);

/// The palette's glow blooms while the icon shrinks.
const _bloom = Interval(0, 450 / 1300, curve: glowCurve);

/// The icon stays while it shrinks and is gone as the magnets arrive.
const _iconFade = Interval(0, 500 / 1300, curve: Easing.emphasizedAccelerate);

/// Each magnet's flight to the middle, 60 ms after the previous one.
const _flights = [
  Interval(250 / 1300, 670 / 1300, curve: glowCurve),
  Interval(310 / 1300, 730 / 1300, curve: glowCurve),
  Interval(370 / 1300, 790 / 1300, curve: glowCurve),
  Interval(430 / 1300, 850 / 1300, curve: glowCurve),
];

/// A magnet fades in over the start of its flight.
const _appearMs = 150;

/// The € lands last, with one small bounce.
const _euroLanding = Interval(620 / 1300, 850 / 1300);

/// The name rises into place under the magnets.
const _name = Interval(650 / 1300, 1000 / 1300, curve: glowCurve);

/// Everything dissolves into the app, faster than it came in.
const _exitStart = 1000 / 1300;
const _exit = Interval(_exitStart, 1, curve: glowCurve);
const _contentExit = Interval(
  _exitStart,
  (_exitStart + 1) / 2,
  curve: Curves.easeIn,
);

const _letters = ['P', 'E', 'C', '€'];

/// Where each magnet sets off, as a fraction of the screen from its centre:
/// P top left, E bottom left, C top right and € bottom right, so the paths
/// close in from both sides without crossing.
const _origins = [
  Offset(-0.38, -0.26),
  Offset(-0.38, 0.26),
  Offset(0.38, -0.26),
  Offset(0.38, 0.26),
];

const _magnetSize = 56.0;

/// Between two magnets of the row, as on the login's brand.
const _magnetGap = 12.0;

/// [Bump]'s rise without its wobble: up a little, then settled.
final _bounce = TweenSequence<double>([
  TweenSequenceItem(
    tween: Tween(
      begin: 1.0,
      end: 1.12,
    ).chain(CurveTween(curve: Curves.easeOutCubic)),
    weight: 35,
  ),
  TweenSequenceItem(
    tween: Tween(
      begin: 1.12,
      end: 1.0,
    ).chain(CurveTween(curve: Curves.easeInOutCubic)),
    weight: 65,
  ),
]);

/// The native splash's icon, in the same 288 px box in the middle of the
/// whole screen (android/app/src/main/res/drawable/launch_background.xml).
const _nativeIcon = Image(
  image: LaunchSplash.icon,
  width: 288,
  height: 288,
  excludeFromSemantics: true,
);

/// The launch splash: takes over from the native Android splash and plays
/// the opening over [child], which is built and routed underneath meanwhile.
///
/// The icon shrinks while the palette's glow blooms, the four magnets
/// P·E·C·€ come in from the edges and gather in the middle (the € lands last
/// with a small bounce), the name appears and everything dissolves into the
/// app, in 1.3 s. A tap skips to the dissolve. With animations removed, the
/// native splash only cross-fades into the app. It is decorative: screen
/// readers never meet it, and it leaves the tree when it ends.
class LaunchSplash extends StatefulWidget {
  const LaunchSplash({super.key, required this.enabled, required this.child});

  /// False shows [child] alone.
  final bool enabled;
  final Widget child;

  /// The native splash's icon, copied from
  /// android/app/src/main/res/drawable-nodpi/splash_icon.png.
  static const icon = AssetImage('assets/images/splash_icon.png');

  @override
  State<LaunchSplash> createState() => _LaunchSplashState();
}

class _LaunchSplashState extends State<LaunchSplash>
    with SingleTickerProviderStateMixin {
  /// Null when the splash never played or is over.
  AnimationController? _controller;
  bool _started = false;

  /// Chosen when the splash starts: animations removed in the system.
  bool _still = false;

  /// Where a tap stopped the opening; the exit dissolves that frame.
  double _stoppedAt = 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.enabled || _started) return;
    _started = true;
    _still = reduceMotion(context);
    _controller = AnimationController(
      vsync: this,
      duration: _still ? _stillLength : _length,
      debugLabel: 'LaunchSplash',
    )..addStatusListener(_handleStatus);
    // Timed from the frame after the first: a cold start's first frame is
    // slow, and timing from it would skip the start of the opening.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller?.forward();
    });
  }

  void _handleStatus(AnimationStatus status) {
    if (!status.isCompleted) return;
    // Over for good: the overlay leaves the tree and nothing keeps ticking.
    _controller!.dispose();
    setState(() => _controller = null);
  }

  void _skip() {
    final controller = _controller;
    if (controller == null || _still || controller.value >= _exitStart) {
      return;
    }
    _stoppedAt = controller.value;
    controller.forward(from: _exitStart);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (controller != null)
          ExcludeSemantics(
            child: GestureDetector(
              // Takes every tap while it shows: the app gets them after.
              behavior: HitTestBehavior.opaque,
              onTap: _skip,
              child: AnimatedBuilder(
                animation: controller,
                builder: (context, _) => _still
                    ? _StillSplash(fade: glowCurve.transform(controller.value))
                    : _Opening(t: controller.value, stoppedAt: _stoppedAt),
              ),
            ),
          ),
      ],
    );
  }
}

/// The ground of the native splash, which follows the phone's dark mode
/// rather than the app's.
Color _nativeGround(BuildContext context) =>
    MediaQuery.platformBrightnessOf(context) == Brightness.dark
    ? splashGroundDark
    : splashGroundLight;

/// The native splash as it was, fading by [fade] into the app.
class _StillSplash extends StatelessWidget {
  const _StillSplash({required this.fade});

  final double fade;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: 1 - fade,
      child: ColoredBox(
        color: _nativeGround(context),
        child: const Center(child: _nativeIcon),
      ),
    );
  }
}

/// The opening at [t] of its timeline. A tap holds every step before the
/// exit where it was, at [stoppedAt].
class _Opening extends StatelessWidget {
  const _Opening({required this.t, required this.stoppedAt});

  final double t;
  final double stoppedAt;

  @override
  Widget build(BuildContext context) {
    final glow = GlowColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final screen = MediaQuery.sizeOf(context);
    final at = math.min(t, stoppedAt);
    final bloom = _bloom.transform(at);
    final name = _name.transform(at);
    final exit = _exit.transform(t);
    // The magnets and the name leave in the first half of the exit, so they
    // are gone before the app shows through and never overlap its text.
    final contentExit = _contentExit.transform(t);

    Widget magnet(int index) {
      final flight = _flights[index];
      final appear = Interval(
        flight.begin,
        flight.begin + _appearMs / 1300,
        curve: Curves.easeOut,
      ).transform(at);
      // From its corner to its place in the row.
      final away = Offset(
        _origins[index].dx * screen.width -
            (index - 1.5) * (_magnetSize + _magnetGap),
        _origins[index].dy * screen.height,
      );
      final scale = index == _letters.length - 1
          ? _bounce.transform(_euroLanding.transform(at))
          : 1.0;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: _magnetGap / 2),
        child: Opacity(
          opacity: appear,
          child: Transform.translate(
            offset: away * (1 - flight.transform(at)),
            child: Transform.scale(
              scale: scale,
              child: MemberOrb(
                color: glow.memberColors[index],
                name: _letters[index],
                size: _magnetSize,
              ),
            ),
          ),
        ),
      );
    }

    return Opacity(
      opacity: 1 - exit,
      child: Transform.scale(
        scale: 1 + 0.04 * exit,
        // Above the app's Material: text needs the theme's style here.
        child: DefaultTextStyle(
          style: textTheme.bodyMedium!,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: _nativeGround(context)),
              // The app's own ground, in the user's palette and theme.
              Opacity(
                opacity: bloom,
                child: const GlowBackdrop(child: SizedBox.shrink()),
              ),
              Center(
                child: Opacity(
                  opacity: 1 - _iconFade.transform(at),
                  child: Transform.scale(
                    scale: 1 - 0.65 * bloom,
                    child: _nativeIcon,
                  ),
                ),
              ),
              Center(
                child: Opacity(
                  opacity: 1 - contentExit,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < _letters.length; i++) magnet(i),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Opacity(
                        opacity: name,
                        child: Transform.translate(
                          offset: Offset(0, 12 * (1 - name)),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              'Piso en Común',
                              style: textTheme.displaySmall,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Decodes the splash icon before the first frame, so the launch splash
/// shows it from that frame on, as the native splash does. Completes on an
/// error too: a missing icon must not hold the app back.
Future<void> precacheSplashIcon() {
  final done = Completer<void>();
  final view = WidgetsBinding.instance.platformDispatcher.implicitView;
  final stream = LaunchSplash.icon.resolve(
    ImageConfiguration(
      bundle: rootBundle,
      devicePixelRatio: view?.devicePixelRatio,
    ),
  );
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (image, synchronousCall) {
      if (!done.isCompleted) done.complete();
      // Held until the first frame has taken it from the image cache.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        image.dispose();
        stream.removeListener(listener);
      });
    },
    onError: (error, stackTrace) {
      if (!done.isCompleted) done.complete();
      stream.removeListener(listener);
    },
  );
  stream.addListener(listener);
  return done.future;
}
