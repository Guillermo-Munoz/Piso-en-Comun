import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/widgets/glow.dart';
import 'appearance.dart';
import 'router.dart';
import 'splash.dart';
import 'theme.dart';

class PisoEnComunApp extends ConsumerWidget {
  const PisoEnComunApp({super.key, this.showSplash = false});

  /// Plays the launch splash over the app as it opens. Only `main` sets it,
  /// so only a cold start shows it.
  final bool showSplash;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider);
    return MaterialApp.router(
      title: 'Piso en Común',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light, appearance.palette),
      darkTheme: buildTheme(Brightness.dark, appearance.palette),
      themeMode: appearance.mode,
      locale: const Locale('es', 'ES'),
      supportedLocales: const [Locale('es', 'ES')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // The splash plays above everything while the app opens underneath.
      builder: (context, child) => LaunchSplash(
        enabled: showSplash,
        child: glowAppBuilder(context, child),
      ),
      routerConfig: ref.watch(routerProvider),
    );
  }
}

/// Paints the glowing backdrop once, behind every route. Screens are
/// transparent, and go_router's pages skip the theme's page transitions, so
/// the backdrop cannot rely on them.
Widget glowAppBuilder(BuildContext context, Widget? child) =>
    GlowBackdrop(child: child ?? const SizedBox.shrink());
