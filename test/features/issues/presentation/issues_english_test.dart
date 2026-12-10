import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:piso_en_comun/features/issues/domain/issue.dart';
import 'package:piso_en_comun/features/issues/presentation/issue_validators.dart';
import 'package:piso_en_comun/features/issues/presentation/issue_widgets.dart';

void main() {
  setUp(() => Intl.defaultLocale = 'en');
  tearDown(() => Intl.defaultLocale = null);

  test('issue statuses and validation messages are in English', () {
    expect(issueStatusLabel(IssueStatus.pending), 'Pending');
    expect(issueStatusLabel(IssueStatus.fixed), 'Fixed');
    expect(validateIssueTitle('   '), 'Say what broke.');
    expect(
      validateIssueDescription('a' * 1001),
      'The description cannot be longer than 1000 characters.',
    );
  });

  test('Spanish stays the default for issue statuses', () {
    Intl.defaultLocale = null;
    expect(issueStatusLabel(IssueStatus.fixed), 'Arreglada');
  });
}
