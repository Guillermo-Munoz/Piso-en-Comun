import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/core/config/env.dart';

void main() {
  group('Env.fromValues', () {
    test('builds the config when URL and publishable key are present', () {
      final env = Env.fromValues(
        supabaseUrl: 'http://127.0.0.1:54321',
        supabasePublishableKey: 'sb_publishable_test',
      );

      expect(env.supabaseUrl, 'http://127.0.0.1:54321');
      expect(env.supabasePublishableKey, 'sb_publishable_test');
    });

    test('throws a descriptive error when the URL is missing', () {
      expect(
        () => Env.fromValues(supabaseUrl: '', supabasePublishableKey: 'key'),
        throwsA(
          isA<MissingEnvError>().having(
            (e) => e.toString(),
            'message',
            contains('SUPABASE_URL'),
          ),
        ),
      );
    });

    test('throws a descriptive error when the publishable key is missing', () {
      expect(
        () => Env.fromValues(
          supabaseUrl: 'http://127.0.0.1:54321',
          supabasePublishableKey: '',
        ),
        throwsA(
          isA<MissingEnvError>().having(
            (e) => e.toString(),
            'message',
            contains('SUPABASE_PUBLISHABLE_KEY'),
          ),
        ),
      );
    });
  });
}
