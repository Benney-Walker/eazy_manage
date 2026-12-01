import 'package:eazy_manage/core/api/api_client.dart';
import 'package:eazy_manage/core/api/describe_error.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('describeError', () {
    test('shows only the backend message of an ApiException', () {
      const e = ApiException('No records found', ApiFailureKind.unknown,
          statusCode: 404);

      expect(describeError(e), 'No records found');
      // toString() keeps the kind and status for logs.
      expect(e.toString(), contains('404'));
    });

    test('falls back to the text of other errors', () {
      expect(describeError(StateError('boom')), 'Bad state: boom');
      expect(describeError(null), 'Something went wrong.');
    });
  });
}
