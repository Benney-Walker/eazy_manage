import 'package:eazy_manage/core/connectivity/outbox.dart';
import 'package:flutter_test/flutter_test.dart';

OutboxEntry _entry(String id) => OutboxEntry(
      id: id,
      method: OutboxMethod.post,
      path: '/a',
      description: 'entry $id',
      queuedAt: DateTime(2026, 1, 1),
    );

void main() {
  late InMemoryOutbox outbox;

  setUp(() => outbox = InMemoryOutbox());
  tearDown(() => outbox.dispose());

  test('counts refusals per entry', () async {
    await outbox.enqueue(_entry('1'));
    await outbox.enqueue(_entry('2'));

    expect(await outbox.recordRefusal('1'), 1);
    expect(await outbox.recordRefusal('1'), 2);
    expect(await outbox.recordRefusal('2'), 1);
  });

  test('an entry that is not queued has no refusals', () async {
    expect(await outbox.recordRefusal('missing'), 0);
  });

  test('removing an entry forgets its refusals', () async {
    await outbox.enqueue(_entry('1'));
    await outbox.recordRefusal('1');
    await outbox.remove('1');
    await outbox.enqueue(_entry('1'));

    expect(await outbox.recordRefusal('1'), 1);
  });
}
