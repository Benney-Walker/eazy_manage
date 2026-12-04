import 'dart:async';

import 'outbox_entry.dart';

export 'in_memory_outbox.dart';
export 'outbox_entry.dart';
export 'outbox_method.dart';

abstract class Outbox {
  /// All currently queued entries, oldest first.
  Future<List<OutboxEntry>> pending();

  /// Number of queued entries (synchronous convenience for badges/labels).
  int get pendingCount;

  /// Emits the pending count whenever it changes.
  Stream<int> get pendingCountStream;

  Future<void> enqueue(OutboxEntry entry);

  Future<void> remove(String id);

  Future<void> clear();

  /// Records that the server refused the entry with [id] once more and
  /// returns its refusal count so far (0 when the entry is not queued).
  /// The count is kept with the entry, so it survives a restart.
  Future<int> recordRefusal(String id);
}
