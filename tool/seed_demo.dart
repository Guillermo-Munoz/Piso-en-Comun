// Creates the demo data on the linked Supabase project, through the same
// functions and permissions the app uses. Safe to run again: it skips what
// already exists.
//
//   SUPABASE_SECRET_KEY=sb_secret_... dart run tool/seed_demo.dart
//
// The secret key is only needed to create confirmed accounts. Pass it as an
// environment variable: never put it in env/dev.json or in the repository.
import 'dart:io';
import 'dart:typed_data';

import 'package:supabase/supabase.dart';

import 'demo_support.dart';

// Fixed ids, so a second run finds the same flat, activities and expenses.
const sharedFlatId = 'a0000000-0000-4000-8000-000000000001';
const privateFlatId = 'a0000000-0000-4000-8000-000000000002';

Future<void> main() async {
  final secret = Platform.environment['SUPABASE_SECRET_KEY'];
  if (secret == null || secret.isEmpty) {
    fail('Set SUPABASE_SECRET_KEY (Project Settings > API Keys > secret).');
  }
  final config = readPublicConfig();
  final admin = SupabaseClient(config.url, secret);

  step('Accounts (password: $demoPassword)');
  for (final MapEntry(key: who, value: (email, name)) in demoAccounts.entries) {
    try {
      await admin.auth.admin.createUser(
        AdminUserAttributes(
          email: email,
          password: demoPassword,
          emailConfirm: true,
          userMetadata: {'display_name': name},
        ),
      );
      step('  created $who <$email>');
    } on AuthException catch (error) {
      if (error.code != 'email_exists' && error.statusCode != '422') rethrow;
      step('  $who <$email> already exists');
    }
  }

  final paula = await signInAs('paula');
  final ana = await signInAs('ana');
  final marcos = await signInAs('marcos');

  step('Shared flat: Paula owner, Ana editor, Marcos reader');
  final today = DateTime.now();
  final start = DateTime(today.year, today.month);
  final end = DateTime(
    today.year + 1,
    today.month,
  ).subtract(const Duration(days: 1));
  await paula.rpc(
    'create_flat',
    params: {
      'p_id': sharedFlatId,
      'p_title': 'Piso Lavapiés (demo)',
      'p_address': 'Calle de Ejemplo 1, 3.º B, Madrid',
      'p_start_date': _date(start),
      'p_end_date': _date(end),
      'p_description': 'Datos de demostración para Piso en Común.',
    },
  );
  await _join(paula, ana, 'ana', 'editor');
  await _join(paula, marcos, 'marcos', 'reader');

  step('Private flat: Ana owner, alone');
  await ana.rpc(
    'create_flat',
    params: {
      'p_id': privateFlatId,
      'p_title': 'Verano en Cádiz (Ana)',
      'p_address': 'Avenida de Ejemplo 7, Cádiz',
      'p_start_date': _date(DateTime(today.year + 1, 7)),
      'p_end_date': _date(DateTime(today.year + 1, 8, 31)),
    },
  );

  step('Agenda of the shared flat');
  final monday = today.add(Duration(days: 8 - today.weekday));
  await _activity(paula, 'b0000000-0000-4000-8000-000000000001', {
    'title': 'Turno de limpieza: cocina',
    'date': _date(monday),
    'start_time': '10:00',
    'end_time': '11:00',
    'category': 'cleaning',
    'area': 'Cocina',
  });
  await _activity(ana, 'b0000000-0000-4000-8000-000000000002', {
    'title': 'Compra semanal',
    'date': _date(monday.add(const Duration(days: 2))),
    'start_time': '19:00',
    'category': 'shopping',
    'notes': 'Lista en la nevera',
  });
  await _activity(paula, 'b0000000-0000-4000-8000-000000000003', {
    'title': 'Reunión de piso',
    'date': _date(monday.add(const Duration(days: 4))),
    'start_time': '21:00',
    'end_time': '22:00',
    'category': 'meeting',
    'area': 'Salón',
  });

  step('Expenses of the shared flat');
  // Ana registers an expense that Marcos paid: who registers and who pays
  // can be different people, and readers can be payers.
  await ana.rpc(
    'save_expense',
    params: {
      'p_id': 'c0000000-0000-4000-8000-000000000001',
      'p_flat_id': sharedFlatId,
      'p_title': 'Internet',
      'p_amount_cents': 4500,
      'p_date': _date(start),
      'p_category': 'bills',
      'p_paid_by': userId(marcos),
      'p_split_mode': 'equal',
      'p_splits': [
        for (final who in [paula, ana, marcos])
          {'user_id': userId(who), 'amount_cents': 1500},
      ],
    },
  );
  await ana.rpc(
    'save_expense',
    params: {
      'p_id': 'c0000000-0000-4000-8000-000000000002',
      'p_flat_id': sharedFlatId,
      'p_title': 'Productos de limpieza',
      'p_amount_cents': 1260,
      'p_date': _date(start.add(const Duration(days: 3))),
      'p_category': 'cleaning_supplies',
      'p_paid_by': userId(ana),
      'p_split_mode': 'custom',
      'p_splits': [
        {'user_id': userId(paula), 'amount_cents': 630},
        {'user_id': userId(ana), 'amount_cents': 630},
      ],
    },
  );

  step('Private document of the shared flat');
  await _document(paula, 'd0000000-0000-4000-8000-000000000001');

  for (final client in [paula, ana, marcos, admin]) {
    await client.dispose();
  }
  stdout.writeln('\nDone. Lucía has no flat: use her to show that outsiders');
  stdout.writeln('cannot open the documents of a flat.');
}

String _date(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Invites [invitee] by email and accepts the code, unless already a member.
Future<void> _join(
  SupabaseClient owner,
  SupabaseClient invitee,
  String who,
  String role,
) async {
  final members = await owner
      .from('flat_members')
      .select('user_id')
      .eq('flat_id', sharedFlatId)
      .eq('user_id', userId(invitee));
  if (members.isNotEmpty) {
    step('  $who is already a member');
    return;
  }
  final (email, _) = demoAccounts[who]!;
  final rows = await owner.rpc<List<dynamic>>(
    'create_invitation',
    params: {'p_flat_id': sharedFlatId, 'p_email': email, 'p_role': role},
  );
  final code = (rows.first as Map<String, dynamic>)['code'] as String;
  await invitee.rpc('accept_invitation', params: {'p_code': code});
  step('  $who joined as $role with code $code');
}

Future<void> _activity(
  SupabaseClient author,
  String id,
  Map<String, dynamic> values,
) async {
  try {
    await author.from('activities').insert({
      'id': id,
      'flat_id': sharedFlatId,
      ...values,
    });
  } on PostgrestException catch (error) {
    if (error.code != '23505') rethrow; // already seeded
  }
}

/// Uploads a tiny PNG as "Inventario de entrada" and registers it.
Future<void> _document(SupabaseClient owner, String id) async {
  final path = '$sharedFlatId/$id';
  final bucket = owner.storage.from('flat-documents');
  if (!await bucket.exists(path)) {
    await bucket.uploadBinary(
      path,
      _onePixelPng,
      fileOptions: const FileOptions(contentType: 'image/png'),
    );
  }
  await owner.rpc(
    'register_document',
    params: {
      'p_id': id,
      'p_flat_id': sharedFlatId,
      'p_title': 'Inventario de entrada',
    },
  );
}

final _onePixelPng = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, //
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, //
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, //
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, //
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82, //
]);
