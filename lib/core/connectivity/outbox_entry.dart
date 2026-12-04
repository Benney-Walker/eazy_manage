import 'outbox_method.dart';

class OutboxEntry {
  final String id;
  final OutboxMethod method;
  final String path;

  final Object? body;

  final String description;

  final DateTime queuedAt;

  const OutboxEntry({
    required this.id,
    required this.method,
    required this.path,
    required this.description,
    required this.queuedAt,
    this.body,
  });
}
