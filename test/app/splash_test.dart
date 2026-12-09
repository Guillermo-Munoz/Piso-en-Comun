import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/app/app.dart';
import 'package:piso_en_comun/app/splash.dart';
import 'package:piso_en_comun/app/theme.dart';
import 'package:piso_en_comun/core/widgets/glow.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';

import '../features/auth/fake_auth_repository.dart';

const _splashIcon = AssetImage('assets/images/splash_icon.png');

/// The native splash draws its icon in a 288 px box in the middle of the
/// screen (800 x 600 in tests).
final _nativeIconRect = Rect.fromCenter(
  center: const Offset(400, 300),
  width: 288,
  height: 288,
);

/// The splash over a screen with one button, wired as the app wires it.
/// [WidgetTester.pumpWidget] draws the first frame; the opening is timed
/// from the next one.
Future<void> _pumpSplash(
  WidgetTester tester, {
  bool enabled = true,
  bool disableAnimations = false,
  VoidCallback? onPressed,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      builder: (context, child) {
        final splash = LaunchSplash(
          enabled: enabled,
          child: glowAppBuilder(context, child),
        );
        if (!disableAnimations) return splash;
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: splash,
        );
      },
      home: Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: onPressed ?? () {},
            child: const Text('Entrar'),
          ),
        ),
      ),
    ),
  );
}

/// One frame. An animation ends on the first frame after its duration.
const _frame = Duration(milliseconds: 16);

Finder get _icon => find.image(_splashIcon);

Finder _ground(Color color) => find.descendant(
  of: find.byType(LaunchSplash),
  matching: find.byWidgetPredicate(
    (widget) => widget is ColoredBox && widget.color == color,
  ),
);

/// Taps where the button lies on screen, whatever covers it.
Future<void> _tapButton(WidgetTester tester) =>
    tester.tapAt(tester.getCenter(find.byType(FilledButton)));

void main() {
  testWidgets('disabled, it shows the app alone', (tester) async {
    var presses = 0;
    await _pumpSplash(tester, enabled: false, onPressed: () => presses++);

    expect(_icon, findsNothing);
    expect(find.byType(MemberOrb), findsNothing);
    expect(tester.binding.transientCallbackCount, 0);
    await _tapButton(tester);
    expect(presses, 1);
  });

  testWidgets(
    'enabled, it starts as the native splash over the app built underneath '
    'and hands the screen over after 1.3 s',
    (tester) async {
      var presses = 0;
      await _pumpSplash(tester, onPressed: () => presses++);

      expect(_icon, findsOneWidget);
      expect(tester.getRect(_icon), _nativeIconRect);
      expect(_ground(splashGroundLight), findsOneWidget);
      expect(find.text('Entrar'), findsOneWidget);
      final app = tester.element(find.byType(Scaffold));

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      expect(find.byType(MemberOrb), findsNWidgets(4));
      expect(
        [
          for (final orb in tester.widgetList<MemberOrb>(
            find.byType(MemberOrb),
          ))
            orb.name,
        ],
        ['P', 'E', 'C', '€'],
      );
      expect(find.text('Piso en Común'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(_frame);
      expect(_icon, findsNothing);
      expect(find.byType(MemberOrb), findsNothing);
      expect(find.text('Piso en Común'), findsNothing);
      expect(
        tester.element(find.byType(Scaffold)),
        same(app),
        reason: 'the app underneath keeps its state',
      );
      await _tapButton(tester);
      expect(presses, 1);
    },
  );

  testWidgets('its first frame follows the phone into dark mode', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await _pumpSplash(tester);

    expect(_ground(splashGroundDark), findsOneWidget);
    expect(_ground(splashGroundLight), findsNothing);
    expect(tester.getRect(_icon), _nativeIconRect);
  });

  testWidgets(
    'with animations removed, the native splash only fades into the app',
    (tester) async {
      await _pumpSplash(tester, disableAnimations: true);
      expect(tester.getRect(_icon), _nativeIconRect);
      expect(_ground(splashGroundLight), findsOneWidget);

      await tester.pump();
      for (var frame = 0; frame < 4; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.getRect(_icon), _nativeIconRect);
        expect(find.byType(MemberOrb), findsNothing);
        expect(find.text('Piso en Común'), findsNothing);
      }

      await tester.pump(const Duration(milliseconds: 100));
      expect(_icon, findsNothing);
      expect(find.byType(MemberOrb), findsNothing);
    },
  );

  testWidgets('a tap takes the splash straight to its exit', (tester) async {
    var presses = 0;
    await _pumpSplash(tester, onPressed: () => presses++);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(MemberOrb), findsNWidgets(4));

    await _tapButton(tester);
    expect(presses, 0, reason: 'the splash takes the tap, not the app');

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(_icon, findsOneWidget, reason: 'still dissolving');

    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(_frame);
    expect(_icon, findsNothing);
    expect(find.byType(MemberOrb), findsNothing);
    await _tapButton(tester);
    expect(presses, 1);
  });

  testWidgets('screen readers never meet the splash', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpSplash(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));

    expect(find.text('Piso en Común'), findsOneWidget);
    // Patterns, not exact labels: a node would merge the splash's texts.
    expect(find.bySemanticsLabel(RegExp('Piso en Común')), findsNothing);
    expect(find.bySemanticsLabel(RegExp('€')), findsNothing);
    expect(find.bySemanticsLabel('Entrar'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('once over, its animation is disposed and nothing ticks', (
    tester,
  ) async {
    final splashControllers = <AnimationController>[];
    final disposed = <Object>[];
    void track(ObjectEvent event) {
      final object = event.object;
      if (event is ObjectCreated &&
          object is AnimationController &&
          object.debugLabel == 'LaunchSplash') {
        splashControllers.add(object);
      } else if (event is ObjectDisposed) {
        disposed.add(object);
      }
    }

    FlutterMemoryAllocations.instance.addListener(track);
    addTearDown(() => FlutterMemoryAllocations.instance.removeListener(track));

    await _pumpSplash(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(_frame);

    expect(_icon, findsNothing);
    expect(splashControllers, hasLength(1));
    expect(disposed, contains(same(splashControllers.single)));
    expect(tester.binding.transientCallbackCount, 0);
  });

  group('the app', () {
    Future<void> open(WidgetTester tester, Widget app) => tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        ],
        child: app,
      ),
    );

    testWidgets('opens without the splash unless main asks for it', (
      tester,
    ) async {
      await open(tester, const PisoEnComunApp());
      await tester.pump();

      expect(_icon, findsNothing);
      expect(find.text('Inicio'), findsOneWidget);
    });

    testWidgets('shows no debug banner', (tester) async {
      await open(tester, const PisoEnComunApp());
      await tester.pump();

      expect(find.byType(CheckedModeBanner), findsNothing);
    });

    testWidgets('is routed underneath while the splash plays', (tester) async {
      await open(tester, const PisoEnComunApp(showSplash: true));
      await tester.pump();

      expect(_icon, findsOneWidget);
      expect(find.text('Inicio'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pump(_frame);
      expect(_icon, findsNothing);
      expect(find.text('Inicio'), findsOneWidget);
    });
  });
}
