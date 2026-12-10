import 'package:flutter/material.dart';

import '../core/widgets/glow.dart';
import '../features/agenda/domain/activity.dart';
import '../features/flats/domain/flat.dart';
import '../l10n/l10n.dart';

/// The one family used across the app, from display to body text.
const appFont = 'Outfit';

/// The accent palettes a user can pick. Each one recolours the gradient,
/// the glow behind every screen and the primary actions; surfaces, money
/// colours and member colours stay the same.
enum AppPalette {
  aurora(
    accent: [Color(0xFF7C3AED), Color(0xFFC026D3), Color(0xFFF472B6)],
    dark: _PaletteTone(
      primary: Color(0xFFD38BFF),
      onPrimary: Color(0xFF2A0745),
      primaryContainer: Color(0xFF3B1758),
      onPrimaryContainer: Color(0xFFF2DCFF),
      secondary: Color(0xFFFF8AD0),
      glowPrimary: Color(0xFFB026FF),
      glowSecondary: Color(0xFFFF3DB8),
    ),
    light: _PaletteTone(
      primary: Color(0xFF8B2BD9),
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFFF0DDFF),
      onPrimaryContainer: Color(0xFF3A0A5E),
      secondary: Color(0xFFB8237E),
      glowPrimary: Color(0xFFD9A8FF),
      glowSecondary: Color(0xFFFFB8E6),
    ),
  ),
  ocean(
    accent: [Color(0xFF2563EB), Color(0xFF0EA5E9), Color(0xFF22D3EE)],
    dark: _PaletteTone(
      primary: Color(0xFF7CC4FF),
      onPrimary: Color(0xFF04294A),
      primaryContainer: Color(0xFF0F3557),
      onPrimaryContainer: Color(0xFFD6ECFF),
      secondary: Color(0xFF67E8F9),
      glowPrimary: Color(0xFF1E6BFF),
      glowSecondary: Color(0xFF00D1FF),
    ),
    light: _PaletteTone(
      primary: Color(0xFF1F6FD1),
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFFD9EBFF),
      onPrimaryContainer: Color(0xFF062E5C),
      secondary: Color(0xFF0E7490),
      glowPrimary: Color(0xFFA9C8FF),
      glowSecondary: Color(0xFFA5F0FF),
    ),
  ),
  ember(
    accent: [Color(0xFFF43F5E), Color(0xFFF97316), Color(0xFFFBBF24)],
    dark: _PaletteTone(
      primary: Color(0xFFFF9E7A),
      onPrimary: Color(0xFF4A1300),
      primaryContainer: Color(0xFF55200F),
      onPrimaryContainer: Color(0xFFFFDCCF),
      secondary: Color(0xFFFFC46B),
      glowPrimary: Color(0xFFFF3D5A),
      glowSecondary: Color(0xFFFF8A00),
    ),
    light: _PaletteTone(
      primary: Color(0xFFC2410C),
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFFFFE2D4),
      onPrimaryContainer: Color(0xFF4A1300),
      secondary: Color(0xFFB45309),
      glowPrimary: Color(0xFFFFB3BE),
      glowSecondary: Color(0xFFFFD29A),
    ),
  ),
  jade(
    accent: [Color(0xFF059669), Color(0xFF10B981), Color(0xFFA3E635)],
    dark: _PaletteTone(
      primary: Color(0xFF6EE7B7),
      onPrimary: Color(0xFF003825),
      primaryContainer: Color(0xFF0B3F2E),
      onPrimaryContainer: Color(0xFFC9F7E3),
      secondary: Color(0xFFBEF264),
      glowPrimary: Color(0xFF00C27A),
      glowSecondary: Color(0xFF7CFF5B),
    ),
    light: _PaletteTone(
      primary: Color(0xFF047857),
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFFD1FAE5),
      onPrimaryContainer: Color(0xFF002E1E),
      secondary: Color(0xFF4D7C0F),
      glowPrimary: Color(0xFFA7F3D0),
      glowSecondary: Color(0xFFD9F99D),
    ),
  );

  const AppPalette({
    required this.accent,
    required this.dark,
    required this.light,
  });

  /// The palette's name in the app's language, for code without a
  /// [BuildContext]; widgets use [labelIn].
  String get label => labelIn(currentL10n);

  /// The palette's name in [l10n]'s language.
  String labelIn(AppLocalizations l10n) => switch (this) {
    aurora => l10n.appPaletteAurora,
    ocean => l10n.appPaletteOcean,
    ember => l10n.appPaletteEmber,
    jade => l10n.appPaletteJade,
  };

  /// The palette's signature gradient, left to right.
  final List<Color> accent;
  final _PaletteTone dark;
  final _PaletteTone light;

  _PaletteTone tone(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;
}

class _PaletteTone {
  const _PaletteTone({
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.glowPrimary,
    required this.glowSecondary,
  });

  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color glowPrimary;
  final Color glowSecondary;
}

/// Colours of the glow world that Material's [ColorScheme] has no role for.
@immutable
class GlowColors extends ThemeExtension<GlowColors> {
  const GlowColors({
    required this.credit,
    required this.creditContainer,
    required this.onCreditContainer,
    required this.debit,
    required this.debitContainer,
    required this.onDebitContainer,
    required this.memberColors,
    required this.categoryTints,
    required this.accent,
    required this.backdrop,
    required this.glowPrimary,
    required this.glowSecondary,
    required this.glassFill,
    required this.glassBorder,
  });

  /// Money a member must receive.
  final Color credit;
  final Color creditContainer;
  final Color onCreditContainer;

  /// Money a member must pay.
  final Color debit;
  final Color debitContainer;
  final Color onDebitContainer;

  /// One colour per flatmate, in joining order.
  final List<Color> memberColors;

  /// Tint for each agenda category.
  final Map<ActivityCategory, Color> categoryTints;

  /// The signature violet-to-pink gradient: primary actions and the balance.
  final List<Color> accent;

  /// Ground colour behind every screen.
  final Color backdrop;

  /// The two light sources glowing at the top of every screen.
  final Color glowPrimary;
  final Color glowSecondary;

  /// Glass surfaces: a translucent fill held by a hairline border.
  final Color glassFill;
  final Color glassBorder;

  /// Falls back to the stock palette when the theme lacks the extension.
  static GlowColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<GlowColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  Color categoryTint(ActivityCategory category) => categoryTints[category]!;

  /// The glow colours of [palette] at [brightness].
  static GlowColors resolve(Brightness brightness, AppPalette palette) {
    final base = brightness == Brightness.dark ? dark : light;
    final tone = palette.tone(brightness);
    return GlowColors(
      credit: base.credit,
      creditContainer: base.creditContainer,
      onCreditContainer: base.onCreditContainer,
      debit: base.debit,
      debitContainer: base.debitContainer,
      onDebitContainer: base.onDebitContainer,
      memberColors: base.memberColors,
      categoryTints: base.categoryTints,
      accent: palette.accent,
      backdrop: base.backdrop,
      glowPrimary: tone.glowPrimary,
      glowSecondary: tone.glowSecondary,
      glassFill: base.glassFill,
      glassBorder: base.glassBorder,
    );
  }

  /// The colour of every member of a flat. Colours follow joining order, so
  /// a flatmate keeps the same colour on every screen.
  Map<String, Color> memberColorsFor(List<FlatMember> members) {
    final ordered = [...members]
      ..sort((a, b) {
        final byDate = a.joinedAt.compareTo(b.joinedAt);
        return byDate != 0 ? byDate : a.userId.compareTo(b.userId);
      });
    return {
      for (final (index, member) in ordered.indexed)
        member.userId: memberColors[index % memberColors.length],
    };
  }

  static const dark = GlowColors(
    credit: Color(0xFF5EE6A8),
    creditContainer: Color(0xFF0E3B2A),
    onCreditContainer: Color(0xFFC8F7E1),
    debit: Color(0xFFFF7A93),
    debitContainer: Color(0xFF4A1322),
    onDebitContainer: Color(0xFFFFDCE3),
    memberColors: _memberColors,
    categoryTints: _categoryTints,
    accent: [Color(0xFF7C3AED), Color(0xFFC026D3), Color(0xFFF472B6)],
    backdrop: Color(0xFF0B0912),
    glowPrimary: Color(0xFFB026FF),
    glowSecondary: Color(0xFFFF3DB8),
    glassFill: Color(0x12FFFFFF),
    glassBorder: Color(0x1FFFFFFF),
  );

  static const light = GlowColors(
    credit: Color(0xFF0E7F52),
    creditContainer: Color(0xFFD3F5E5),
    onCreditContainer: Color(0xFF00391F),
    debit: Color(0xFFC21F45),
    debitContainer: Color(0xFFFFE0E6),
    onDebitContainer: Color(0xFF5C0718),
    memberColors: _memberColors,
    categoryTints: _categoryTints,
    accent: [Color(0xFF7C3AED), Color(0xFFC026D3), Color(0xFFF472B6)],
    backdrop: Color(0xFFF7F3FC),
    glowPrimary: Color(0xFFD9A8FF),
    glowSecondary: Color(0xFFFFB8E6),
    glassFill: Color(0xB3FFFFFF),
    glassBorder: Color(0x1A3B1260),
  );

  static const _memberColors = [
    Color(0xFFA855F7),
    Color(0xFFEC4899),
    Color(0xFF3B82F6),
    Color(0xFF22D3EE),
    Color(0xFFF59E0B),
    Color(0xFF34D399),
  ];

  static const _categoryTints = {
    ActivityCategory.cleaning: Color(0xFF34D399),
    ActivityCategory.shopping: Color(0xFFF59E0B),
    ActivityCategory.technician: Color(0xFF38BDF8),
    ActivityCategory.meeting: Color(0xFFEC4899),
  };

  @override
  GlowColors copyWith() => this;

  @override
  GlowColors lerp(GlowColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return GlowColors(
      credit: mix(credit, other.credit),
      creditContainer: mix(creditContainer, other.creditContainer),
      onCreditContainer: mix(onCreditContainer, other.onCreditContainer),
      debit: mix(debit, other.debit),
      debitContainer: mix(debitContainer, other.debitContainer),
      onDebitContainer: mix(onDebitContainer, other.onDebitContainer),
      memberColors: t < 0.5 ? memberColors : other.memberColors,
      categoryTints: {
        for (final category in ActivityCategory.values)
          category: mix(
            categoryTints[category]!,
            other.categoryTints[category]!,
          ),
      },
      accent: [
        for (var i = 0; i < accent.length; i++) mix(accent[i], other.accent[i]),
      ],
      backdrop: mix(backdrop, other.backdrop),
      glowPrimary: mix(glowPrimary, other.glowPrimary),
      glowSecondary: mix(glowSecondary, other.glowSecondary),
      glassFill: mix(glassFill, other.glassFill),
      glassBorder: mix(glassBorder, other.glassBorder),
    );
  }
}

const _darkScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFFD38BFF),
  onPrimary: Color(0xFF2A0745),
  primaryContainer: Color(0xFF3B1758),
  onPrimaryContainer: Color(0xFFF2DCFF),
  secondary: Color(0xFFFF8AD0),
  onSecondary: Color(0xFF4A0632),
  secondaryContainer: Color(0xFF4A1A3B),
  onSecondaryContainer: Color(0xFFFFD8EE),
  tertiary: Color(0xFF8FB0FF),
  onTertiary: Color(0xFF0B1F57),
  tertiaryContainer: Color(0xFF1C2D63),
  onTertiaryContainer: Color(0xFFDCE4FF),
  error: Color(0xFFFF7A93),
  onError: Color(0xFF4A0618),
  errorContainer: Color(0xFF4A1322),
  onErrorContainer: Color(0xFFFFDCE3),
  surface: Color(0xFF0B0912),
  onSurface: Color(0xFFF4F0FA),
  onSurfaceVariant: Color(0xFFB4AAC6),
  surfaceContainerLowest: Color(0xFF09070F),
  surfaceContainerLow: Color(0xFF13101B),
  surfaceContainer: Color(0xFF181421),
  surfaceContainerHigh: Color(0xFF201B2B),
  surfaceContainerHighest: Color(0xFF2A2436),
  outline: Color(0xFF746A86),
  outlineVariant: Color(0xFF2E283A),
  inverseSurface: Color(0xFFF4F0FA),
  onInverseSurface: Color(0xFF1B1424),
  inversePrimary: Color(0xFF8B2BD9),
  shadow: Color(0xFF000000),
  scrim: Color(0xFF000000),
  surfaceTint: Color(0x00000000),
);

const _lightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF8B2BD9),
  onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFFF0DDFF),
  onPrimaryContainer: Color(0xFF3A0A5E),
  secondary: Color(0xFFB8237E),
  onSecondary: Color(0xFFFFFFFF),
  secondaryContainer: Color(0xFFFFD8EE),
  onSecondaryContainer: Color(0xFF4A0632),
  tertiary: Color(0xFF2F55C9),
  onTertiary: Color(0xFFFFFFFF),
  tertiaryContainer: Color(0xFFDCE4FF),
  onTertiaryContainer: Color(0xFF0B1F57),
  error: Color(0xFFC21F45),
  onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFFFE0E6),
  onErrorContainer: Color(0xFF5C0718),
  surface: Color(0xFFF7F3FC),
  onSurface: Color(0xFF1B1424),
  onSurfaceVariant: Color(0xFF5E536C),
  surfaceContainerLowest: Color(0xFFFFFFFF),
  surfaceContainerLow: Color(0xFFFBF8FE),
  surfaceContainer: Color(0xFFFFFFFF),
  surfaceContainerHigh: Color(0xFFF1EAF8),
  surfaceContainerHighest: Color(0xFFE9E0F2),
  outline: Color(0xFF8A7E99),
  outlineVariant: Color(0xFFE2D8EC),
  inverseSurface: Color(0xFF2A2133),
  onInverseSurface: Color(0xFFF4F0FA),
  inversePrimary: Color(0xFFD38BFF),
  shadow: Color(0xFF1B0A2E),
  scrim: Color(0xFF000000),
  surfaceTint: Color(0x00000000),
);

ThemeData buildTheme(
  Brightness brightness, [
  AppPalette palette = AppPalette.aurora,
]) {
  final dark = brightness == Brightness.dark;
  final tone = palette.tone(brightness);
  final colors = (dark ? _darkScheme : _lightScheme).copyWith(
    primary: tone.primary,
    onPrimary: tone.onPrimary,
    primaryContainer: tone.primaryContainer,
    onPrimaryContainer: tone.onPrimaryContainer,
    secondary: tone.secondary,
    inversePrimary: palette
        .tone(dark ? Brightness.light : Brightness.dark)
        .primary,
  );
  final glow = GlowColors.resolve(brightness, palette);
  final base = ThemeData(
    colorScheme: colors,
    useMaterial3: true,
    fontFamily: appFont,
  );
  final text = base.textTheme;

  TextStyle? display(TextStyle? style, FontWeight weight, double spacing) =>
      style?.copyWith(fontWeight: weight, letterSpacing: spacing, height: 1.08);

  final textTheme = text.copyWith(
    displayLarge: display(text.displayLarge, FontWeight.w300, -1.8),
    displayMedium: display(text.displayMedium, FontWeight.w300, -1.4),
    displaySmall: display(text.displaySmall, FontWeight.w400, -1),
    headlineLarge: display(text.headlineLarge, FontWeight.w400, -0.8),
    headlineMedium: display(text.headlineMedium, FontWeight.w500, -0.6),
    headlineSmall: display(text.headlineSmall, FontWeight.w500, -0.4),
    titleLarge: display(text.titleLarge, FontWeight.w600, -0.3),
    titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    labelLarge: text.labelLarge?.copyWith(
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
    ),
  );

  final cardShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(20),
    side: BorderSide(color: glow.glassBorder),
  );
  OutlineInputBorder field(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );

  return base.copyWith(
    textTheme: textTheme,
    // Screens are transparent: the glowing backdrop behind them is painted
    // by the page transition, so every route carries it.
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: glow.backdrop,
    extensions: [glow],
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: const GlowPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.scrolledUnder)
            ? glow.backdrop.withValues(alpha: 0.86)
            : Colors.transparent,
      ),
      foregroundColor: colors.onSurface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: textTheme.titleLarge?.copyWith(color: colors.onSurface),
    ),
    cardTheme: CardThemeData(
      color: glow.glassFill,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: cardShape,
      margin: const EdgeInsets.symmetric(vertical: 6),
    ),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      iconColor: colors.onSurfaceVariant,
    ),
    dividerTheme: DividerThemeData(color: glow.glassBorder, space: 1),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.primary,
      foregroundColor: colors.onPrimary,
      shape: const StadiumBorder(),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 54),
        shape: const StadiumBorder(),
        textStyle: textTheme.labelLarge?.copyWith(fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 54),
        shape: const StadiumBorder(),
        side: BorderSide(color: glow.glassBorder),
        backgroundColor: glow.glassFill,
        textStyle: textTheme.labelLarge?.copyWith(fontSize: 16),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(shape: const StadiumBorder()),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        side: BorderSide(color: glow.glassBorder),
        backgroundColor: glow.glassFill,
        selectedBackgroundColor: colors.primaryContainer,
        selectedForegroundColor: colors.onPrimaryContainer,
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: const StadiumBorder(),
      side: BorderSide(color: glow.glassBorder),
      backgroundColor: glow.glassFill,
      selectedColor: colors.primaryContainer,
      checkmarkColor: colors.onPrimaryContainer,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: glow.glassFill,
      border: field(glow.glassBorder),
      enabledBorder: field(glow.glassBorder),
      focusedBorder: field(colors.primary, 1.6),
      errorBorder: field(colors.error),
      focusedErrorBorder: field(colors.error, 1.6),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: colors.inverseSurface,
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: colors.onInverseSurface,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    tabBarTheme: TabBarThemeData(
      labelStyle: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      dividerColor: glow.glassBorder,
      indicatorColor: colors.primary,
      labelColor: colors.primary,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: textTheme.headlineSmall?.copyWith(
        color: colors.onSurface,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: colors.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: colors.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: colors.surfaceContainerHigh,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: colors.primary,
      selectionColor: colors.primary.withValues(alpha: 0.32),
      selectionHandleColor: colors.primary,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.primary),
  );
}

/// Shared-axis transition: the new screen slides in a short distance and
/// fades up while the old one recedes. Each screen sits on its own glowing
/// backdrop, so screens never show through each other mid-transition. With
/// animations turned off in the system, screens simply cross-fade.
class GlowPageTransitionsBuilder extends PageTransitionsBuilder {
  const GlowPageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 300);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final page = GlowBackdrop(child: child);
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return FadeTransition(opacity: animation, child: page);
    }
    final enter = CurvedAnimation(
      parent: animation,
      curve: glowCurve,
      reverseCurve: glowCurve.flipped,
    );
    final exit = CurvedAnimation(parent: secondaryAnimation, curve: glowCurve);
    return SlideTransition(
      position: Tween(
        begin: const Offset(0.1, 0),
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
          child: page,
        ),
      ),
    );
  }
}
