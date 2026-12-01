import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/app/appearance.dart';
import 'package:piso_en_comun/app/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _container(Map<String, Object> stored) async {
  SharedPreferences.setMockInitialValues(stored);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('starts light with the Aurora palette when nothing was chosen', () async {
    final container = await _container({});

    final appearance = container.read(appearanceProvider);

    expect(appearance.mode, ThemeMode.light);
    expect(appearance.palette, AppPalette.aurora);
  });

  test('restores the mode and palette saved earlier', () async {
    final container = await _container({
      'appearance.mode': 'dark',
      'appearance.palette': 'jade',
    });

    final appearance = container.read(appearanceProvider);

    expect(appearance.mode, ThemeMode.dark);
    expect(appearance.palette, AppPalette.jade);
  });

  test('ignores unknown stored values', () async {
    final container = await _container({
      'appearance.mode': 'sepia',
      'appearance.palette': 'neon',
    });

    final appearance = container.read(appearanceProvider);

    expect(appearance.mode, ThemeMode.light);
    expect(appearance.palette, AppPalette.aurora);
  });

  test('a change is applied and saved on the device', () async {
    final container = await _container({});
    final controller = container.read(appearanceProvider.notifier);

    await controller.setMode(ThemeMode.system);
    await controller.setPalette(AppPalette.ocean);

    expect(container.read(appearanceProvider).mode, ThemeMode.system);
    expect(container.read(appearanceProvider).palette, AppPalette.ocean);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('appearance.mode'), 'system');
    expect(prefs.getString('appearance.palette'), 'ocean');
  });

  test('works in memory when no device storage is available', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container
        .read(appearanceProvider.notifier)
        .setPalette(AppPalette.ember);

    expect(container.read(appearanceProvider).palette, AppPalette.ember);
  });

  test('each palette gives the theme its own primary colour', () {
    final primaries = {
      for (final palette in AppPalette.values)
        buildTheme(Brightness.dark, palette).colorScheme.primary,
    };

    expect(primaries, hasLength(AppPalette.values.length));
  });
}
