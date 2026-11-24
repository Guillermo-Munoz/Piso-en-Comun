import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/widgets/glow.dart';
import 'appearance.dart';
import 'router.dart';
import 'theme.dart';

class PisoEnComunApp extends ConsumerWidget {
  const PisoEnComunApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider);
    return MaterialApp.router(
      title: 'Piso en Común',
      theme: buildTheme(Brightness.light, appearance.palette),
      darkTheme: buildTheme(Brightness.dark, appearance.palette),
      themeMode: appearance.mode,
      locale: const Locale('es', 'ES'),
      supportedLocales: const [Locale('es', 'ES')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: glowAppBuilder,
      routerConfig: ref.watch(routerProvider),
    );
  }
}

/// Paints the glowing backdrop once, behind every route. Screens are
/// transparent, and go_router's pages skip the theme's page transitions, so
/// the backdrop cannot rely on them.
Widget glowAppBuilder(BuildContext context, Widget? child) =>
    GlowBackdrop(child: child ?? const SizedBox.shrink());
