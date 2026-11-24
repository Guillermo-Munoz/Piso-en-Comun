import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme.dart';

/// Device storage for small preferences. Null keeps them in memory only;
/// `main` overrides it with the device's storage.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

/// How the app looks: light, dark or following the system, and which
/// accent palette colours it.
@immutable
class Appearance {
  const Appearance({
    this.mode = ThemeMode.dark,
    this.palette = AppPalette.aurora,
  });

  final ThemeMode mode;
  final AppPalette palette;

  Appearance copyWith({ThemeMode? mode, AppPalette? palette}) => Appearance(
    mode: mode ?? this.mode,
    palette: palette ?? this.palette,
  );
}

final appearanceProvider = NotifierProvider<AppearanceController, Appearance>(
  AppearanceController.new,
);

/// Holds the chosen appearance and keeps it on the device, so the app opens
/// the way the user left it.
class AppearanceController extends Notifier<Appearance> {
  static const _modeKey = 'appearance.mode';
  static const _paletteKey = 'appearance.palette';

  SharedPreferences? get _prefs => ref.read(sharedPreferencesProvider);

  @override
  Appearance build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    const fallback = Appearance();
    T? byName<T extends Enum>(List<T> values, String? name) {
      for (final value in values) {
        if (value.name == name) return value;
      }
      return null;
    }

    return Appearance(
      mode:
          byName(ThemeMode.values, prefs?.getString(_modeKey)) ?? fallback.mode,
      palette:
          byName(AppPalette.values, prefs?.getString(_paletteKey)) ??
          fallback.palette,
    );
  }

  Future<void> setMode(ThemeMode mode) async {
    state = state.copyWith(mode: mode);
    await _prefs?.setString(_modeKey, mode.name);
  }

  Future<void> setPalette(AppPalette palette) async {
    state = state.copyWith(palette: palette);
    await _prefs?.setString(_paletteKey, palette.name);
  }
}
