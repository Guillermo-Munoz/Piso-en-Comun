// Acceptance criterion 3 against the real project: the same invitation is
// accepted from two "devices" at the same time and only one membership may
// exist afterwards. Needs the demo accounts (load supabase/demo_data.sql
// first); it uses only the publishable key.
//
//   dart run tool/check_concurrent_accept.dart
//
// It creates a throwaway flat owned by Paula, invites Lucía, and archives the
// flat at the end so it stays out of the way.
import 'dart:io';

import 'package:uuid/uuid.dart';

import 'demo_support.dart';

Future<void> main() async {
  final paula = await signInAs('paula');
  // Two independent sessions of Lucía: two devices.
  final luciaPhone = await signInAs('lucia');
  final luciaLaptop = await signInAs('lucia');

  final flatId = const Uuid().v4();
  final today = DateTime.now();
  step('Paula creates a test flat and invites Lucía');
  await paula.rpc(
    'create_flat',
    params: {
      'p_id': flatId,
      'p_title': 'Prueba de concurrencia ${today.toIso8601String()}',
      'p_address': 'Sin dirección',
      'p_start_date': today.toIso8601String().substring(0, 10),
      'p_end_date': today.toIso8601String().substring(0, 10),
    },
  );
  final rows = await paula.rpc<List<dynamic>>(
    'create_invitation',
    params: {
      'p_flat_id': flatId,
      'p_email': demoAccounts['lucia']!.$1,
      'p_role': 'editor',
    },
  );
  final code = (rows.first as Map<String, dynamic>)['code'] as String;

  step('Lucía accepts $code from two devices at the same time');
  final results = await Future.wait([
    for (final device in [luciaPhone, luciaLaptop])
      device
          .rpc<List<dynamic>>('accept_invitation', params: {'p_code': code})
          .then<Object>((r) => r.first as Map<String, dynamic>)
          .catchError((Object error) => error),
  ]);
  for (final (i, result) in results.indexed) {
    step('  device ${i + 1}: $result');
  }

  final memberships = await paula
      .from('flat_members')
      .select('user_id, role')
      .eq('flat_id', flatId)
      .eq('user_id', userId(luciaPhone));

  await paula.rpc(
    'set_flat_archived',
    params: {'p_flat_id': flatId, 'p_archived': true},
  );
  for (final client in [paula, luciaPhone, luciaLaptop]) {
    await client.dispose();
  }

  final bothAnswered = results.every((r) => r is Map<String, dynamic>);
  final created = results
      .whereType<Map<String, dynamic>>()
      .where((r) => r['already_member'] == false)
      .length;
  if (memberships.length == 1 && bothAnswered && created == 1) {
    stdout.writeln(
      '\nOK: one membership; one device joined and the other got the '
      'existing membership.',
    );
    exit(0);
  }
  stderr.writeln(
    '\nFAILED: ${memberships.length} memberships, '
    '$created requests created one, all answered: $bothAnswered.',
  );
  exit(1);
}
