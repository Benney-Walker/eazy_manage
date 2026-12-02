import 'dart:async';

import 'outbox.dart';
import 'sync_engine.dart';

class LocalFirstWriter {
  final SyncEngine _engine;
  final bool Function() _isOnline;

  LocalFirstWriter({
    required SyncEngine engine,
    required bool Function() isOnline,
  })  : _engine = engine,
        _isOnline = isOnline;

  /// Saves a write that must survive being offline (payments, scores,
  /// conduct). Returns true when the server accepted it now, false when it is
  /// queued to sync later. When the app is online and the server refuses it,
  /// throws the [ApiException] carrying the backend's message, and nothing is
  /// kept (see [SyncEngine.submit]).
  Future<bool> submit({
    required OutboxMethod method,
    required String path,
    required String description,
    Object? body,
  }) async {
    final entry = OutboxEntry(
      id: _newId(),
      method: method,
      path: path,
      description: description,
      body: body,
      queuedAt: DateTime.now(),
    );
    final online = _isOnline();
    final sent = await _engine.submit(entry, sendNow: online);
    if (online) {
      // Push anything older that is still waiting.
      unawaited(_engine.drainNow());
    }
    return sent;
  }

  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_counter++}';

  static int _counter = 0;
}