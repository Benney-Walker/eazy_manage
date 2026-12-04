import 'package:eazy_manage/core/connectivity/sync_refusal.dart';
import 'package:flutter_test/flutter_test.dart';

SyncRefusal _refusal(int count) => SyncRefusal(
      description: 'Payment',
      message: 'Term fees not added',
      refusalCount: count,
      maxRefusals: 3,
    );

void main() {
  test('below the limit it is kept and says how many refusals so far', () {
    final refusal = _refusal(2);

    expect(refusal.removed, isFalse);
    expect(refusal.notificationMessage,
        'Refused by the server (2 of 3; removed at 3): Term fees not added');
  });

  test('at the limit it is removed and asks the user to enter it again', () {
    final refusal = _refusal(3);

    expect(refusal.removed, isTrue);
    expect(refusal.notificationMessage,
        'Removed after the server refused it 3 times: Term fees not added. '
        'Enter it again if it is still needed.');
  });
}
