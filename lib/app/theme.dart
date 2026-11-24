import 'package:flutter/material.dart';

import '../features/agenda/domain/activity.dart';
import '../features/flats/domain/flat.dart';

/// Display face for headlines and titles; body text keeps the platform face.
const displayFont = 'BricolageGrotesque';

/// Ink used on post-its and magnets in both themes: they are physical
/// objects, so they keep their colour at night.
const fridgeInk = Color(0xFF1C2230);

/// Colours of the fridge door that Material's [ColorScheme] has no role for.
@immutable
class FridgeColors extends ThemeExtension<FridgeColors> {
  const FridgeColors({
    required this.credit,
    required this.onCreditContainer,
    required this.creditContainer,
    required this.debit,
    required this.debitContainer,
    required this.onDebitContainer,
    required this.magnets,
    required this.postIts,
  });

  /// Money a member must receive.
  final Color credit;
  final Color creditContainer;
  final Color onCreditContainer;

  /// Money a member must pay.
  final Color debit;
  final Color debitContainer;
  final Color onDebitContainer;

  /// One saturated magnet per flatmate, in joining order.
  final List<Color> magnets;

  /// Post-it colour for each agenda category.
  final Map<ActivityCategory, Color> postIts;

  /// Falls back to the stock palette when the theme lacks the extension.
  static FridgeColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<FridgeColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  Color postIt(ActivityCategory category) => postIts[category]!;

  /// The magnet colour of every member of a flat. Colours follow joining
  /// order, so a flatmate keeps the same colour on every screen.
  Map<String, Color> magnetsFor(List<FlatMember> members) {
    final ordered = [...members]
      ..sort((a, b) {
        final byDate = a.joinedAt.compareTo(b.joinedAt);
        return byDate != 0 ? byDate : a.userId.compareTo(b.userId);
      });
    return {
      for (final (index, member) in ordered.indexed)
        member.userId: magnets[index % magnets.length],
    };
  }

  static const light = FridgeColors(
    credit: Color(0xFF0B7A55),
    creditContainer: Color(0xFFC9F2DF),
    onCreditContainer: Color(0xFF00391F),
    debit: Color(0xFFC6311F),
    debitContainer: Color(0xFFFFE0DA),
    onDebitContainer: Color(0xFF5C0F07),
    magnets: _magnets,
    postIts: {
      ActivityCategory.cleaning: Color(0xFFB8F27C),
      ActivityCategory.shopping: Color(0xFFFFE45C),
      ActivityCategory.technician: Color(0xFF8FD3FF),
      ActivityCategory.meeting: Color(0xFFFFA9C9),
    },
  );

  static const dark = FridgeColors(
    credit: Color(0xFF5FD3A2),
    creditContainer: Color(0xFF0F5A3F),
    onCreditContainer: Color(0xFFC9F2DF),
    debit: Color(0xFFFF8A7A),
    debitContainer: Color(0xFF7A1E14),
    onDebitContainer: Color(0xFFFFE0DA),
    magnets: _magnets,
    postIts: {
      ActivityCategory.cleaning: Color(0xFFA3D96C),
      ActivityCategory.shopping: Color(0xFFE9CF4E),
      ActivityCategory.technician: Color(0xFF7DBCE6),
      ActivityCategory.meeting: Color(0xFFE891B2),
    },
  );

  static const _magnets = [
    Color(0xFF2E5BFF),
    Color(0xFFF2542D),
    Color(0xFF14B38A),
    Color(0xFF8B5CF6),
    Color(0xFFFF9F1C),
    Color(0xFFE84A8A),
  ];

  @override
  FridgeColors copyWith() => this;

  @override
  FridgeColors lerp(FridgeColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return FridgeColors(
      credit: mix(credit, other.credit),
      creditContainer: mix(creditContainer, other.creditContainer),
      onCreditContainer: mix(onCreditContainer, other.onCreditContainer),
      debit: mix(debit, other.debit),
      debitContainer: mix(debitContainer, other.debitContainer),
      onDebitContainer: mix(onDebitContainer, other.onDebitContainer),
      magnets: t < 0.5 ? magnets : other.magnets,
      postIts: {
        for (final category in ActivityCategory.values)
          category: mix(postIts[category]!, other.postIts[category]!),
      },
    );
  }
}

const _lightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF2448C9),
  onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFFDCE4FF),
  onPrimaryContainer: Color(0xFF0E2275),
  secondary: Color(0xFF6E5600),
  onSecondary: Color(0xFFFFFFFF),
  secondaryContainer: Color(0xFFFFE45C),
  onSecondaryContainer: Color(0xFF2E2400),
  tertiary: Color(0xFF0B7A55),
  onTertiary: Color(0xFFFFFFFF),
  tertiaryContainer: Color(0xFFC9F2DF),
  onTertiaryContainer: Color(0xFF00391F),
  error: Color(0xFFC6311F),
  onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFFFE0DA),
  onErrorContainer: Color(0xFF5C0F07),
  surface: Color(0xFFF3F5F8),
  onSurface: fridgeInk,
  onSurfaceVariant: Color(0xFF4E5666),
  surfaceContainerLowest: Color(0xFFFFFFFF),
  surfaceContainerLow: Color(0xFFFAFBFC),
  surfaceContainer: Color(0xFFFFFFFF),
  surfaceContainerHigh: Color(0xFFE9EDF2),
  surfaceContainerHighest: Color(0xFFE1E6ED),
  outline: Color(0xFF7D8696),
  outlineVariant: Color(0xFFD5DAE1),
  inverseSurface: Color(0xFF283041),
  onInverseSurface: Color(0xFFEEF1F6),
  inversePrimary: Color(0xFF9DB2FF),
  shadow: Color(0xFF0E1420),
  scrim: Color(0xFF000000),
  surfaceTint: Color(0x00000000),
);

const _darkScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFF9DB2FF),
  onPrimary: Color(0xFF0E2275),
  primaryContainer: Color(0xFF2D47A8),
  onPrimaryContainer: Color(0xFFE0E6FF),
  secondary: Color(0xFFF2CE4C),
  onSecondary: Color(0xFF2E2400),
  secondaryContainer: Color(0xFFE9CF4E),
  onSecondaryContainer: Color(0xFF2E2400),
  tertiary: Color(0xFF5FD3A2),
  onTertiary: Color(0xFF00391F),
  tertiaryContainer: Color(0xFF0F5A3F),
  onTertiaryContainer: Color(0xFFC9F2DF),
  error: Color(0xFFFF8A7A),
  onError: Color(0xFF5C0F07),
  errorContainer: Color(0xFF7A1E14),
  onErrorContainer: Color(0xFFFFE0DA),
  surface: Color(0xFF131926),
  onSurface: Color(0xFFE8ECF4),
  onSurfaceVariant: Color(0xFFAEB6C6),
  surfaceContainerLowest: Color(0xFF0E131D),
  surfaceContainerLow: Color(0xFF182030),
  surfaceContainer: Color(0xFF1C2435),
  surfaceContainerHigh: Color(0xFF242D40),
  surfaceContainerHighest: Color(0xFF2C364B),
  outline: Color(0xFF6B7488),
  outlineVariant: Color(0xFF343D52),
  inverseSurface: Color(0xFFE8ECF4),
  onInverseSurface: Color(0xFF1C2230),
  inversePrimary: Color(0xFF2448C9),
  shadow: Color(0xFF000000),
  scrim: Color(0xFF000000),
  surfaceTint: Color(0x00000000),
);

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final colors = dark ? _darkScheme : _lightScheme;
  final base = ThemeData(colorScheme: colors, useMaterial3: true);
  final text = base.textTheme;

  TextStyle? display(TextStyle? style, FontWeight weight, double spacing) =>
      style?.copyWith(
        fontFamily: displayFont,
        fontWeight: weight,
        letterSpacing: spacing,
        height: 1.1,
      );

  final textTheme = text.copyWith(
    displayLarge: display(text.displayLarge, FontWeight.w800, -1.5),
    displayMedium: display(text.displayMedium, FontWeight.w800, -1.2),
    displaySmall: display(text.displaySmall, FontWeight.w800, -1),
    headlineLarge: display(text.headlineLarge, FontWeight.w800, -0.8),
    headlineMedium: display(text.headlineMedium, FontWeight.w800, -0.6),
    headlineSmall: display(text.headlineSmall, FontWeight.w700, -0.4),
    titleLarge: display(text.titleLarge, FontWeight.w700, -0.3),
    titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
  );

  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));

  return base.copyWith(
    textTheme: textTheme,
    scaffoldBackgroundColor: colors.surface,
    extensions: [dark ? FridgeColors.dark : FridgeColors.light],
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: FridgePageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      foregroundColor: colors.onSurface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 2,
      shadowColor: colors.shadow.withValues(alpha: 0.2),
      centerTitle: false,
      titleTextStyle: textTheme.titleLarge?.copyWith(color: colors.onSurface),
    ),
    cardTheme: CardThemeData(
      color: colors.surfaceContainer,
      elevation: dark ? 0 : 1,
      shadowColor: colors.shadow.withValues(alpha: 0.18),
      surfaceTintColor: Colors.transparent,
      shape: shape,
      margin: const EdgeInsets.symmetric(vertical: 6),
    ),
    listTileTheme: ListTileThemeData(
      shape: shape,
      iconColor: colors.onSurfaceVariant,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.primary,
      foregroundColor: colors.onPrimary,
      elevation: 3,
      extendedTextStyle: textTheme.labelLarge?.copyWith(
        fontFamily: displayFont,
        fontWeight: FontWeight.w700,
        fontSize: 16,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        textStyle: textTheme.labelLarge?.copyWith(
          fontFamily: displayFont,
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size(64, 52)),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: const StadiumBorder(),
      side: BorderSide(color: colors.outlineVariant),
      selectedColor: colors.secondaryContainer,
      checkmarkColor: colors.onSecondaryContainer,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerLowest,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colors.outlineVariant),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    tabBarTheme: TabBarThemeData(
      labelStyle: textTheme.titleSmall?.copyWith(
        fontFamily: displayFont,
        fontWeight: FontWeight.w700,
      ),
      dividerColor: colors.outlineVariant,
    ),
    dialogTheme: DialogThemeData(
      titleTextStyle: textTheme.headlineSmall?.copyWith(
        color: colors.onSurface,
      ),
    ),
  );
}

/// Shared-axis transition: the new screen slides in a short distance and
/// fades up while the old one recedes. With animations turned off in the
/// system, screens simply cross-fade.
class FridgePageTransitionsBuilder extends PageTransitionsBuilder {
  const FridgePageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 380);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return FadeTransition(opacity: animation, child: child);
    }
    const curve = Cubic(0.16, 1, 0.3, 1);
    final enter = CurvedAnimation(
      parent: animation,
      curve: curve,
      reverseCurve: curve.flipped,
    );
    final exit = CurvedAnimation(parent: secondaryAnimation, curve: curve);
    return SlideTransition(
      position: Tween(
        begin: const Offset(0.12, 0),
        end: Offset.zero,
      ).animate(enter),
      child: FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: const Interval(0, 0.6, curve: Curves.easeOut),
        ),
        child: SlideTransition(
          position: Tween(
            begin: Offset.zero,
            end: const Offset(-0.06, 0),
          ).animate(exit),
          child: FadeTransition(
            opacity: Tween(begin: 1.0, end: 0.6).animate(exit),
            child: child,
          ),
        ),
      ),
    );
  }
}
