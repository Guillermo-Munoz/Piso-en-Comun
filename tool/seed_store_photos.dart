// Adds the photos the Play Store screenshots show to the demo flats: a cover
// for "Piso Lavapiés (demo)" (Paula) and "Verano en Cádiz" (Ana), and a few
// breakdowns with photos. Safe to run again: covers are replaced and the
// breakdowns use fixed ids, so nothing is duplicated.
//
//   dart run tool/seed_store_photos.dart <folder with the photos>
//
// The folder must contain cover_living_room.jpg, cover_seaside.jpg,
// issue_dripping_tap.jpg and one more issue_*.jpg photo.
import 'dart:io';

import 'package:supabase/supabase.dart';
import 'package:uuid/uuid.dart';

import 'demo_support.dart';

const _coversBucket = 'flat-covers';
const _issuePhotosBucket = 'flat-issue-photos';

/// Fixed ids from a name, so a second run finds the same breakdown.
String _fixedId(String name) =>
    const Uuid().v5(Namespace.url.value, 'piso-en-comun/store/$name');

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    fail('Usage: dart run tool/seed_store_photos.dart <photos folder>');
  }
  final folder = Directory(args.single);
  File photo(String name) {
    final file = File('${folder.path}/$name');
    if (!file.existsSync()) fail('Missing ${file.path}');
    return file;
  }

  final extraIssue =
      folder
          .listSync()
          .whereType<File>()
          .map((f) => f.uri.pathSegments.last)
          .where((n) => n.startsWith('issue_') && n != 'issue_dripping_tap.jpg')
          .toList()
        ..sort();
  if (extraIssue.isEmpty) fail('Missing a second issue_*.jpg photo');

  final paula = await signInAs('paula');
  final ana = await signInAs('ana');

  final lavapies = await _flatId(paula, 'Lavapi');
  final cadiz = await _flatId(ana, 'Cádiz');

  step('Cover of Lavapiés (as Paula)');
  await _setCover(paula, lavapies, photo('cover_living_room.jpg'));
  step('Cover of Cádiz (as Ana)');
  await _setCover(ana, cadiz, photo('cover_seaside.jpg'));

  step('Breakdowns in Lavapiés');
  await _report(
    ana,
    lavapies,
    name: 'tap',
    title: 'Gotea el grifo de la cocina',
    description:
        'Gotea toda la noche aunque esté bien cerrado. '
        'Habrá que cambiar la junta.',
    photo: photo('issue_dripping_tap.jpg'),
  );
  await _report(
    paula,
    lavapies,
    name: 'second',
    title: _secondIssueTitle(extraIssue.first),
    description:
        'Lo he visto esta mañana. Mejor no tocarlo hasta que venga '
        'alguien a mirarlo.',
    photo: photo(extraIssue.first),
  );
  final bulb = await _report(
    paula,
    lavapies,
    name: 'bulb',
    title: 'Bombilla del pasillo fundida',
    description: 'Ya hay bombillas de repuesto en el armario de la entrada.',
  );
  await paula.rpc('set_issue_status', params: {'p_id': bulb, 'p_fixed': true});

  await paula.dispose();
  await ana.dispose();
  step('Done');
}

String _secondIssueTitle(String file) => switch (file) {
  'issue_broken_blind.jpg' => 'Persiana del salón atascada',
  _ when file.contains('lamp') || file.contains('bulb') =>
    'Lámpara del salón rota',
  _ when file.contains('damp') || file.contains('stain') =>
    'Mancha de humedad en el baño',
  _ when file.contains('washing') => 'Pierde agua la lavadora',
  _ => 'Algo roto en el salón',
};

Future<String> _flatId(SupabaseClient client, String titlePart) async {
  final rows = await client.from('flats').select('id, title');
  final match = rows.where((f) => (f['title'] as String).contains(titlePart));
  if (match.isEmpty) fail('No flat with "$titlePart" for this account');
  return match.first['id'] as String;
}

Future<void> _setCover(SupabaseClient client, String flatId, File file) async {
  final path = '$flatId/${const Uuid().v4()}';
  await client.storage
      .from(_coversBucket)
      .uploadBinary(
        path,
        await file.readAsBytes(),
        fileOptions: const FileOptions(contentType: 'image/jpeg'),
      );
  final previous = await client.rpc(
    'set_flat_cover',
    params: {'p_flat_id': flatId, 'p_path': path},
  );
  if (previous is String) {
    await client.storage.from(_coversBucket).remove([previous]);
  }
}

/// Reports a breakdown once; returns its id.
Future<String> _report(
  SupabaseClient client,
  String flatId, {
  required String name,
  required String title,
  required String description,
  File? photo,
}) async {
  final id = _fixedId(name);
  if (photo != null) {
    final bucket = client.storage.from(_issuePhotosBucket);
    final path = '$flatId/$id';
    if (!await bucket.exists(path)) {
      await bucket.uploadBinary(
        path,
        await photo.readAsBytes(),
        fileOptions: const FileOptions(contentType: 'image/jpeg'),
      );
    }
  }
  await client.rpc(
    'report_issue',
    params: {
      'p_id': id,
      'p_flat_id': flatId,
      'p_title': title,
      'p_description': description,
      'p_has_photo': photo != null,
    },
  );
  return id;
}
