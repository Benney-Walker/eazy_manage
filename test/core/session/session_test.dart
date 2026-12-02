import 'package:eazy_manage/core/navigation/nav_item.dart';
import 'package:eazy_manage/core/session/session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppRole', () {
    test('round-trips every role through its backend value', () {
      for (final role in AppRole.values) {
        expect(AppRole.fromBackend(role.backendValue), role);
      }
    });

    test('parsing is case- and whitespace-insensitive', () {
      expect(AppRole.fromBackend(' accountant '), AppRole.accountant);
      expect(AppRole.fromBackend('Principal'), AppRole.principal);
    });

    test('unknown roles grant nothing', () {
      expect(AppRole.fromBackend('GENERAL_STAFF'), isNull);
      expect(AppRole.fromBackend(''), isNull);
      expect(AppRole.fromBackend(null), isNull);
    });

    test('parseAll keeps known roles in order, once each', () {
      expect(
        AppRole.parseAll(
            ['ACCOUNTANT', 'GENERAL_STAFF', 'principal', 'ACCOUNTANT', null]),
        [AppRole.accountant, AppRole.principal],
      );
      expect(AppRole.parseAll(['GENERAL_STAFF']), isEmpty);
    });
  });

  group('Session.initials', () {
    Session session(String name) => Session(
          fullName: name,
          organizationName: 'Daffodils International School',
          roles: const [AppRole.principal],
          role: AppRole.principal,
        );

    test('uses first and last name initials', () {
      expect(session('Gertrude Ayensu').initials, 'GA');
      expect(session('kofi  ama  mensah').initials, 'KM');
    });

    test('handles single names and blanks', () {
      expect(session('Ben').initials, 'B');
      expect(session('   ').initials, '?');
    });
  });

  group('AuthState.notice', () {
    test('carries the reason the app signed the user out', () {
      const state =
          AuthState.unauthenticated(notice: 'Session expired. Login again');

      expect(state.isAuthenticated, isFalse);
      expect(state.notice, 'Session expired. Login again');
    });

    test('is empty after a normal start or sign-out', () {
      expect(const AuthState.unauthenticated().notice, isNull);
      expect(const AuthState.unknown().notice, isNull);
    });
  });
}
