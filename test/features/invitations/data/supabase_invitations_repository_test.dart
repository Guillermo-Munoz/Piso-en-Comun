import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:piso_en_comun/features/invitations/data/supabase_invitations_repository.dart';
import 'package:supabase/supabase.dart';

void main() {
  late List<http.Request> requests;
  late int status;

  SupabaseInvitationsRepository repository() {
    final client = MockClient((request) async {
      requests.add(request);
      return http.Response(
        jsonEncode(status == 200 ? {'sent': true} : {'error': 'email_failed'}),
        status,
        headers: {'content-type': 'application/json'},
      );
    });
    return SupabaseInvitationsRepository(
      SupabaseClient(
        'https://project.test',
        'sb_publishable_test',
        httpClient: client,
      ),
    );
  }

  setUp(() {
    requests = [];
    status = 200;
  });

  test(
    'the code is emailed through the send-invitation-email function',
    () async {
      await repository().sendInvitationEmail(
        invitationId: 'inv-1',
        code: 'ABCDE-23456',
      );

      expect(requests, hasLength(1));
      expect(requests.single.method, 'POST');
      expect(requests.single.url.path, '/functions/v1/send-invitation-email');
      expect(jsonDecode(requests.single.body), {
        'invitation_id': 'inv-1',
        'code': 'ABCDE-23456',
      });
    },
  );

  test('a failed send is reported as an error', () async {
    status = 503;

    await expectLater(
      repository().sendInvitationEmail(invitationId: 'inv-1', code: 'X'),
      throwsA(isA<FunctionException>()),
    );
  });
}
