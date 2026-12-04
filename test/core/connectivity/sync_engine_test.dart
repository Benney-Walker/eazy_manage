import 'package:dio/dio.dart';
import 'package:eazy_manage/core/api/api_client.dart';
import 'package:eazy_manage/core/api/token_storage.dart';
import 'package:eazy_manage/core/connectivity/outbox.dart';
import 'package:eazy_manage/core/connectivity/sync_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/scripted_adapter.dart';

OutboxEntry _entry(String id, String path) => OutboxEntry(
      id: id,
      method: OutboxMethod.post,
      path: path,
      description: 'entry $id',
      body: const {'k': 'v'},
      queuedAt: DateTime(2026, 1, 1),
    );

void main() {
  late InMemoryOutbox outbox;
  late ScriptedAdapter adapter;
  late SyncEngine engine;

  Future<void> arrange(ScriptedAdapter a, List<OutboxEntry> entries) async {
    adapter = a;
    final dio = Dio(BaseOptions(
      baseUrl: 'http://test.local/api',
      validateStatus: (_) => true,
    ))
      ..httpClientAdapter = adapter;
    // Credentials in memory, so the interceptor never touches secure storage.
    final api = ApiClient(storage: TokenStorage(), dio: dio)
      ..setCredentials(token: 'access', refreshToken: 'refresh');
    outbox = InMemoryOutbox();
    for (final e in entries) {
      await outbox.enqueue(e);
    }
    engine = SyncEngine(api, outbox);
  }

  tearDown(() {
    engine.dispose();
    outbox.dispose();
  });

  test('drains every entry when the server accepts them', () async {
    await arrange(ScriptedAdapter(), [_entry('1', '/a'), _entry('2', '/b')]);

    await engine.drainNow();

    expect(await outbox.pending(), isEmpty);
    expect(adapter.calls, ['/a', '/b']);
    expect(engine.state.phase, SyncPhase.idle);
    expect(engine.state.rejected, 0);
    expect(engine.state.lastSyncedAt, isNotNull);
  });

  test('a rejected entry stays queued but does not block later entries',
      () async {
    await arrange(
      ScriptedAdapter(statusByPath: {'/a': 409}),
      [_entry('1', '/a'), _entry('2', '/b')],
    );

    await engine.drainNow();

    final remaining = await outbox.pending();
    expect(remaining.map((e) => e.id), ['1']);
    expect(adapter.calls, ['/a', '/b']);
    expect(engine.state.phase, SyncPhase.error);
    expect(engine.state.rejected, 1);
    expect(engine.state.pending, 1);
    expect(engine.state.lastError, contains('refused by the server'));
  });

  test('a network failure stops the drain and keeps everything queued',
      () async {
    await arrange(
      ScriptedAdapter(unreachable: {'/a'}),
      [_entry('1', '/a'), _entry('2', '/b')],
    );

    await engine.drainNow();

    expect((await outbox.pending()).map((e) => e.id), ['1', '2']);
    expect(adapter.calls, ['/a']);
    expect(engine.state.phase, SyncPhase.error);
    expect(engine.state.rejected, 0);
  });

  test('a server error (5xx) stops the drain', () async {
    await arrange(
      ScriptedAdapter(statusByPath: {'/a': 503}),
      [_entry('1', '/a'), _entry('2', '/b')],
    );

    await engine.drainNow();

    expect(adapter.calls, ['/a']);
    expect((await outbox.pending()).length, 2);
  });

  group('SyncEngine.submit (a save made while online)', () {
    test('sends at once and removes the entry when the server accepts it',
        () async {
      await arrange(ScriptedAdapter(), const []);

      final sent = await engine.submit(_entry('1', '/a'), sendNow: true);

      expect(sent, isTrue);
      expect(adapter.calls, ['/a']);
      expect(await outbox.pending(), isEmpty);
    });

    test('a refusal throws the backend message and keeps nothing', () async {
      await arrange(ScriptedAdapter(statusByPath: {'/a': 409}), const []);

      await expectLater(
        engine.submit(_entry('1', '/a'), sendNow: true),
        throwsA(isA<ApiException>()
            .having((e) => e.message, 'message', 'status 409')),
      );
      expect(await outbox.pending(), isEmpty);
    });

    test('an unreachable server keeps the entry queued', () async {
      await arrange(ScriptedAdapter(statusByPath: {'/a': 503}), const []);

      final sent = await engine.submit(_entry('1', '/a'), sendNow: true);

      expect(sent, isFalse);
      expect((await outbox.pending()).map((e) => e.id), ['1']);
    });

    test('offline it only queues', () async {
      await arrange(ScriptedAdapter(), const []);

      final sent = await engine.submit(_entry('1', '/a'), sendNow: false);

      expect(sent, isFalse);
      expect(adapter.calls, isEmpty);
      expect((await outbox.pending()).map((e) => e.id), ['1']);
    });
  });

  test('every refusal found by a sync is reported with the message and count',
      () async {
    await arrange(
      ScriptedAdapter(statusByPath: {'/a': 409}),
      [_entry('1', '/a')],
    );
    final reported = <String>[];
    engine.onRefused = (refusal) => reported.add(
        '${refusal.description}: ${refusal.message} (${refusal.refusalCount})');

    await engine.drainNow();
    await engine.drainNow();

    expect(reported, ['entry 1: status 409 (1)', 'entry 1: status 409 (2)']);
    expect((await outbox.pending()).map((e) => e.id), ['1']);
    expect(engine.state.rejected, 1);
  });

  test('an entry refused three times is removed and reported as removed',
      () async {
    await arrange(
      ScriptedAdapter(statusByPath: {'/a': 400}),
      [_entry('1', '/a'), _entry('2', '/b')],
    );
    final refusals = <SyncRefusal>[];
    engine.onRefused = refusals.add;

    for (var sync = 0; sync < SyncEngine.maxRefusals; sync++) {
      await engine.drainNow();
    }

    expect(await outbox.pending(), isEmpty);
    expect(refusals.map((r) => r.removed), [false, false, true]);
    expect(refusals.last.notificationMessage, contains('Removed'));
    expect(engine.state.rejected, 0);
    expect(engine.state.lastError, contains('removed after 3 refusals'));
  });

  test('server outages do not count as refusals', () async {
    await arrange(
      ScriptedAdapter(statusByPath: {'/a': 503}),
      [_entry('1', '/a')],
    );
    final refusals = <SyncRefusal>[];
    engine.onRefused = refusals.add;

    for (var sync = 0; sync < SyncEngine.maxRefusals + 1; sync++) {
      await engine.drainNow();
    }

    expect(refusals, isEmpty);
    expect((await outbox.pending()).map((e) => e.id), ['1']);
  });

  group('SyncEngine.isTransientFailure', () {
    ApiException ex(ApiFailureKind kind, [int? code]) =>
        ApiException('x', kind, statusCode: code);

    test('retries network, server and session failures', () {
      expect(SyncEngine.isTransientFailure(ex(ApiFailureKind.network)), isTrue);
      expect(SyncEngine.isTransientFailure(ex(ApiFailureKind.server, 500)),
          isTrue);
      expect(
          SyncEngine.isTransientFailure(ex(ApiFailureKind.unauthorized, 401)),
          isTrue);
    });

    test('retries 408 / 429 and status-less unknown failures', () {
      expect(SyncEngine.isTransientFailure(ex(ApiFailureKind.unknown)), isTrue);
      expect(SyncEngine.isTransientFailure(ex(ApiFailureKind.unknown, 408)),
          isTrue);
      expect(SyncEngine.isTransientFailure(ex(ApiFailureKind.unknown, 429)),
          isTrue);
    });

    test('treats other 4xx and 403 as permanent rejections', () {
      expect(SyncEngine.isTransientFailure(ex(ApiFailureKind.forbidden, 403)),
          isFalse);
      for (final code in [400, 404, 409, 422]) {
        expect(SyncEngine.isTransientFailure(ex(ApiFailureKind.unknown, code)),
            isFalse,
            reason: 'status $code');
      }
    });
  });
}
