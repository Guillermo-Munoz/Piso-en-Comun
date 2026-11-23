// Shared helpers for the demo scripts in tool/. Pure Dart: run with
// `dart run tool/<script>.dart`.
import 'dart:convert';
import 'dart:io';

import 'package:supabase/supabase.dart';

/// Demo accounts. All share [demoPassword]; the addresses use the reserved
/// example.com domain, so no real person receives anything.
const demoAccounts = {
  'paula': ('paula.demo@example.com', 'Paula'),
  'ana': ('ana.demo@example.com', 'Ana'),
  'marcos': ('marcos.demo@example.com', 'Marcos'),
  'lucia': ('lucia.demo@example.com', 'Lucía'),
};

const demoPassword = 'PisoDemo-2026';

/// URL and publishable key from env/dev.json (the same file the app uses),
/// overridable with SUPABASE_URL / SUPABASE_PUBLISHABLE_KEY.
({String url, String publishableKey}) readPublicConfig() {
  final env = Platform.environment;
  var url = env['SUPABASE_URL'];
  var key = env['SUPABASE_PUBLISHABLE_KEY'];
  final file = File('env/dev.json');
  if ((url == null || key == null) && file.existsSync()) {
    final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    url ??= json['SUPABASE_URL'] as String?;
    key ??= json['SUPABASE_PUBLISHABLE_KEY'] as String?;
  }
  if (url == null || key == null) {
    fail('Missing SUPABASE_URL or SUPABASE_PUBLISHABLE_KEY (env/dev.json).');
  }
  return (url: url, publishableKey: key);
}

/// A client signed in as one demo account, like one device of that person.
Future<SupabaseClient> signInAs(String who) async {
  final config = readPublicConfig();
  final client = SupabaseClient(config.url, config.publishableKey);
  final (email, _) = demoAccounts[who]!;
  try {
    await client.auth.signInWithPassword(email: email, password: demoPassword);
  } on AuthException catch (error) {
    fail(
      'Could not sign in as $email (${error.message}). '
      'Load supabase/demo_data.sql first (see README).',
    );
  }
  return client;
}

String userId(SupabaseClient client) => client.auth.currentUser!.id;

Never fail(String message) {
  stderr.writeln('ERROR: $message');
  exit(1);
}

void step(String message) => stdout.writeln('• $message');
