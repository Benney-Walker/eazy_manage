import 'package:eazy_manage/features/staff/data/staff_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('passwordProblem (mirrors backend PasswordResetRules)', () {
    test('accepts 8 to 72 characters', () {
      expect(passwordProblem('a' * 8), isNull);
      expect(passwordProblem('a' * 72), isNull);
      expect(passwordProblem('p@ss word+&#%'), isNull);
    });

    test('rejects blank, short and long passwords', () {
      expect(passwordProblem(''), 'New password is required');
      expect(passwordProblem('        '), 'New password is required');
      expect(passwordProblem('a' * 7), 'Password must be at least 8 characters');
      expect(passwordProblem('a' * 73), 'Password must be at most 72 characters');
    });

    test('rejects leading or trailing spaces', () {
      expect(passwordProblem(' abcdefgh'), "Password can't start or end with a space");
      expect(passwordProblem('abcdefgh '), "Password can't start or end with a space");
    });
  });

  group('mayResetPassword', () {
    test('a principal may reset anyone', () {
      expect(
          mayResetPassword(
              callerRoles: ['PRINCIPAL'], targetRoles: ['PRINCIPAL']),
          isTrue);
      expect(
          mayResetPassword(
              callerRoles: ['PRINCIPAL'], targetRoles: ['TEACHING_STAFF']),
          isTrue);
    });

    test('an administrator may reset anyone except a principal', () {
      expect(
          mayResetPassword(
              callerRoles: ['ADMINISTRATOR'], targetRoles: ['ACCOUNTANT']),
          isTrue);
      expect(
          mayResetPassword(
              callerRoles: ['ADMINISTRATOR'],
              targetRoles: ['TEACHING_STAFF', 'PRINCIPAL']),
          isFalse);
    });

    test('teachers and accountants may not reset passwords', () {
      expect(
          mayResetPassword(
              callerRoles: ['TEACHING_STAFF', 'ACCOUNTANT'],
              targetRoles: ['TEACHING_STAFF']),
          isFalse);
      expect(mayResetPassword(callerRoles: const [], targetRoles: const []),
          isFalse);
    });

    test('role names are compared case-insensitively', () {
      expect(
          mayResetPassword(
              callerRoles: [' administrator '], targetRoles: ['principal']),
          isFalse);
    });
  });
}
