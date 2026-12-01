import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

/// Host side of `integration_test/screenshots_test.dart`: writes each PNG
/// the app reports into SHOTS_DIR (default build/screenshots).
Future<void> main() => integrationDriver(
  responseDataCallback: (data) async {
    final dir = Directory(
      Platform.environment['SHOTS_DIR'] ?? 'build/screenshots',
    )..createSync(recursive: true);
    final shots = (data?['screenshots'] as Map?) ?? const {};
    for (final MapEntry(:key, :value) in shots.entries) {
      File('${dir.path}/$key.png').writeAsBytesSync(base64Decode(value));
    }
    stdout.writeln('Saved ${shots.length} screenshots to ${dir.path}');
  },
);
