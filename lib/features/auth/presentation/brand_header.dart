import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/fridge.dart';

/// The app's welcome: four magnets drop onto the door one after another and
/// settle with a bounce above the name. Still when animations are off.
class BrandHeader extends StatefulWidget {
  const BrandHeader({super.key});

  @override
  State<BrandHeader> createState() => _BrandHeaderState();
}

class _BrandHeaderState extends State<BrandHeader>
    with SingleTickerProviderStateMixin {
  static const _letters = ['P', 'E', 'C', '€'];

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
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
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fridge = FridgeColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        ExcludeSemantics(
          child: SizedBox(
            height: 76,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final (i, letter) in _letters.indexed)
                  _DroppingMagnet(
                    animation: CurvedAnimation(
                      parent: _controller,
                      curve: Interval(
                        i * 0.12,
                        0.55 + i * 0.12,
                        curve: Curves.elasticOut,
                      ),
                    ),
                    tilt: i.isEven ? -0.08 : 0.07,
                    child: Magnet(
                      color: fridge.magnets[i],
                      name: letter,
                      size: 52,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Piso en Común',
          style: textTheme.displaySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          'La agenda, los gastos y los documentos del piso, en un solo sitio.',
          style: textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _DroppingMagnet extends AnimatedWidget {
  const _DroppingMagnet({
    required Animation<double> animation,
    required this.tilt,
    required this.child,
  }) : super(listenable: animation);

  final double tilt;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = (listenable as Animation<double>).value;
    return Opacity(
      opacity: t.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, (1 - t) * -70),
        child: Transform.rotate(
          angle: tilt * t,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: child,
          ),
        ),
      ),
    );
  }
}
