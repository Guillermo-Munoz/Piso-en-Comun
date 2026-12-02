// Acceptance criterion of the recurring expenses against the real project:
// two requests generate the same month at the same time and only one expense
// per template may exist afterwards. Needs the demo accounts (load
// supabase/demo_data.sql first); it uses only the publishable key.
//
//   dart run tool/check_concurrent_generate.dart
//
// The project is read through readPublicConfig() (SUPABASE_URL and
// SUPABASE_PUBLISHABLE_KEY override env/dev.json). It saves a throwaway
// template in "Piso Lavapiés (demo)" as Paula, generates a far-future month
// from two sessions at once, and deletes the generated expense and the
// template at the end.
import 'dart:io';

import 'package:supabase/supabase.dart';
import 'package:uuid/uuid.dart';

import 'demo_support.dart';

/// Far enough ahead that no real generation uses it.
const _month = '2030-01-01';

/// Fixed id, so a second run reuses (and cleans) the same template.
final _templateId = const Uuid().v5(
  Namespace.url.value,
  'piso-en-comun/check/concurrent-generate-template',
);

Future<void> main() async {
  // Two independent sessions of Paula: two devices.
  final phone = await signInAs('paula');
  final laptop = await signInAs('paula');
  final paulaId = userId(phone);

  final flatId = await _flatId(phone, 'Lavapi');

  step('Paula saves a throwaway template in Lavapiés');
  final splits = [
    {'user_id': paulaId, 'amount_cents': 1000},
  ];
  await phone.rpc<dynamic>(
    'save_expense_template',
    params: {
      'p_id': _templateId,
      'p_flat_id': flatId,
      'p_title': 'Prueba de concurrencia',
      'p_amount_cents': 1000,
      'p_category': 'other',
      'p_paid_by': paulaId,
      'p_split_mode': 'custom',
      'p_day_of_month': 1,
      'p_splits': splits,
    },
  );
  await _deleteRun(phone);

  step('Two devices generate $_month at the same time');
  final results = await Future.wait([
    for (final device in [phone, laptop])
      device
          .rpc<List<dynamic>>(
            'generate_month_expenses',
            params: {
              'p_flat_id': flatId,
              'p_month': _month,
              'p_items': [
                {
                  'template_id': _templateId,
                  'expense_id': const Uuid().v4(),
                  'amount_cents': 1000,
                  'splits': splits,
                },
              ],
            },
          )
          .then<Object>((r) => r.single as Map<String, dynamic>)
          .catchError((Object error) => error),
  ]);
  for (final (i, result) in results.indexed) {
    step('  device ${i + 1}: $result');
  }

  final runs = await phone
      .from('expense_template_runs')
      .select('expense_id')
      .eq('template_id', _templateId)
      .eq('month', _month);

  final answers = results.whereType<Map<String, dynamic>>().toList();
  final bothAnswered = answers.length == results.length;
  final created = answers.where((r) => r['created'] == true).length;
  final expenseIds = answers.map((r) => r['expense_id']).toSet();
  final sameExpense =
      expenseIds.length == 1 &&
      runs.length == 1 &&
      runs.single['expense_id'] == expenseIds.single;

  step('Cleaning up');
  await _deleteRun(phone);
  await phone.rpc<dynamic>(
    'delete_expense_template',
    params: {'p_id': _templateId},
  );
  for (final client in [phone, laptop]) {
    await client.dispose();
  }

  if (bothAnswered && created == 1 && sameExpense) {
    stdout.writeln(
      '\nPASS: one expense for the month; one request created it and the '
      'other got the same expense.',
    );
    exit(0);
  }
  stderr.writeln(
    '\nFAIL: ${runs.length} generated expenses, $created requests created '
    'one, both answered: $bothAnswered, expense ids: $expenseIds.',
  );
  exit(1);
}

Future<String> _flatId(SupabaseClient client, String titlePart) async {
  final rows = await client.from('flats').select('id, title');
  final match = rows.where((f) => (f['title'] as String).contains(titlePart));
  if (match.isEmpty) fail('No flat with "$titlePart" for this account');
  return match.first['id'] as String;
}

/// Deletes the expense generated for [_month], if any; its run goes with it.
Future<void> _deleteRun(SupabaseClient client) async {
  final runs = await client
      .from('expense_template_runs')
      .select('expense_id')
      .eq('template_id', _templateId)
      .eq('month', _month);
  for (final run in runs) {
    await client.rpc<dynamic>(
      'delete_expense',
      params: {'p_id': run['expense_id']},
    );
  }
}
