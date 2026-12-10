import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/issues/domain/issue.dart';
import 'package:piso_en_comun/features/issues/presentation/issue_validators.dart';

import '../fakes.dart';

void main() {
  test('pending breakdowns come first, newest first within each status', () {
    final sorted = sortIssues([
      testIssue(
        id: 'old-fixed',
        status: IssueStatus.fixed,
        createdAt: DateTime(2026, 9, 1),
      ),
      testIssue(id: 'old-pending', createdAt: DateTime(2026, 9, 2)),
      testIssue(
        id: 'new-fixed',
        status: IssueStatus.fixed,
        createdAt: DateTime(2026, 10, 1),
      ),
      testIssue(id: 'new-pending', createdAt: DateTime(2026, 10, 2)),
    ]);

    expect(sorted.map((i) => i.id), [
      'new-pending',
      'old-pending',
      'new-fixed',
      'old-fixed',
    ]);
  });

  test('a title is required and limited like in the database', () {
    expect(validateIssueTitle('   '), 'Di qué se ha roto.');
    expect(validateIssueTitle('Grifo roto'), isNull);
    expect(validateIssueTitle('a' * 100), isNull);
    expect(validateIssueTitle('a' * 101), isNotNull);
  });

  test('the description is optional and limited like in the database', () {
    expect(validateIssueDescription(''), isNull);
    expect(validateIssueDescription('a' * 1000), isNull);
    expect(validateIssueDescription('a' * 1001), isNotNull);
  });

  test('the status is read from its database value', () {
    expect(IssueStatus.parse('fixed'), IssueStatus.fixed);
    expect(() => IssueStatus.parse('broken'), throwsArgumentError);
  });
}
