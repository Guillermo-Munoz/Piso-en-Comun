import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'app/appearance.dart';
import 'app/splash.dart';
import 'core/config/env.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Decoded while the native splash is still up, so the launch splash draws
  // the same icon from its first frame.
  final splashIcon = precacheSplashIcon();

  final env = Env.fromEnvironment();
  // Every locale, so dates follow whichever language the user picks.
  await initializeDateFormatting();
  await Supabase.initialize(
    url: env.supabaseUrl,
    publishableKey: env.supabasePublishableKey,
    // No flow signs in through a redirect (Google uses a native ID token and
    // password recovery an emailed code). Left on, any app could hand
    // MainActivity a link carrying another account's tokens and replace the
    // session.
    authOptions: const FlutterAuthClientOptions(detectSessionInUri: false),
  );

  final prefs = await SharedPreferences.getInstance();
  await splashIcon;

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const PisoEnComunApp(showSplash: true),
    ),
  );
}
