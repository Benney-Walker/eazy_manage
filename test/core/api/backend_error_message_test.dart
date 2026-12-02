import 'dart:convert';
import 'dart:typed_data';

import 'package:eazy_manage/core/api/backend_error_message.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('backendErrorMessage', () {
    test('reads message from ApiException / service bodies', () {
      expect(
        backendErrorMessage({
          'timestamp': '2026-12-02T08:00:00',
          'status': 409,
          'error': 'Conflict',
          'message': 'Criteria already exist',
          'path': '/api/admin/v1/new-grading-criteria',
        }),
        'Criteria already exist',
      );
      expect(backendErrorMessage({'message': 'Class has no students'}),
          'Class has no students');
    });

    test('joins validation field errors, one per line, in order', () {
      final body = {
        'status': 400,
        'error': 'Bad Request',
        'message': {
          'firstName': 'First name is required',
          'parentPhoneNumber': 'Phone number must be 10 digits',
        },
        'errors': {
          'firstName': 'First name is required',
          'parentPhoneNumber': 'Phone number must be 10 digits',
        },
      };
      expect(backendErrorMessage(body),
          'First name is required\nPhone number must be 10 digits');
    });

    test('uses the user-facing error of the 401 entry point', () {
      expect(
        backendErrorMessage({
          'status': 401,
          'error': 'Session expired. Login again',
          'message': 'Full authentication is required to access this resource',
        }),
        'Session expired. Login again',
      );
    });

    test('ignores bare reason phrases in error', () {
      expect(backendErrorMessage({'status': 404, 'error': 'Not Found'}), isNull);
      expect(
        backendErrorMessage({
          'error': 'Forbidden',
          'message': 'You do not have permission to perform this action',
        }),
        'You do not have permission to perform this action',
      );
    });

    test('reads plain-text bodies', () {
      expect(backendErrorMessage('Invalid staff Id'), 'Invalid staff Id');
      expect(backendErrorMessage('  Institution already exist \n'),
          'Institution already exist');
    });

    test('reads JSON sent as text or bytes (PDF downloads)', () {
      const json = '{"status":404,"error":"Not Found","message":"No results found"}';
      expect(backendErrorMessage(json), 'No results found');
      expect(backendErrorMessage(Uint8List.fromList(utf8.encode(json))),
          'No results found');
      expect(backendErrorMessage(utf8.encode('Invalid staff Id')),
          'Invalid staff Id');
    });

    test("reads the backend's 'message key typo", () {
      expect(backendErrorMessage({"'message": 'No recent payments'}),
          'No recent payments');
    });

    test('reads errors lists of strings or records', () {
      expect(backendErrorMessage({'errors': ['A', 'B', 'A']}), 'A\nB');
      expect(
        backendErrorMessage({
          'errors': [
            {'studentId': 'STD1', 'message': 'Regular is required'},
          ],
        }),
        'Regular is required',
      );
    });

    test('returns null when there is nothing to show', () {
      expect(backendErrorMessage(null), isNull);
      expect(backendErrorMessage(''), isNull);
      expect(backendErrorMessage({'message': '   '}), isNull);
      expect(backendErrorMessage('<html><body>502 Bad Gateway</body></html>'),
          isNull);
      expect(backendErrorMessage('{not json'), isNull);
    });

    test('cuts very long bodies', () {
      final text = backendErrorMessage('x' * 1000)!;
      expect(text.length, 301);
      expect(text.endsWith('…'), isTrue);
    });
  });
}
