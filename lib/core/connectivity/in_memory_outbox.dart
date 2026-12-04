import 'dart:async';

import 'outbox.dart';

class InMemoryOutbox implements Outbox {
  final List<OutboxEntry> _entries = [];
  final Map<String, int> _refusalCounts = {};
  final _countController = StreamController<int>.broadcast();

  @override
  Future<List<OutboxEntry>> pending() async => List.unmodifiable(_entries);

  @override
  int get pendingCount => _entries.length;

  @override
  Stream<int> get pendingCountStream => _countController.stream;

  @override
  Future<void> enqueue(OutboxEntry entry) async {
    _entries.add(entry);
    _emit();
  }

  @override
  Future<void> remove(String id) async {
    _entries.removeWhere((e) => e.id == id);
    _refusalCounts.remove(id);
    _emit();
  }

  @override
  Future<void> clear() async {
    _entries.clear();
    _refusalCounts.clear();
    _emit();
  }

  @override
  Future<int> recordRefusal(String id) async {
    final isQueued = _entries.any((e) => e.id == id);
    if (!isQueued) {
      return 0;
    }
    final count = (_refusalCounts[id] ?? 0) + 1;
    _refusalCounts[id] = count;
    return count;
  }

  void _emit() {
    if (!_countController.isClosed) {
      _countController.add(_entries.length);
    }
  }

  void dispose() => _countController.close();
}
