/// One refusal of a queued save, found by a sync: what was refused, the
/// backend's reason, and how many times the server has refused it so far.
class SyncRefusal {
  /// The queued save, e.g. "Payment ₵150.00 for Ama Mensah".
  final String description;

  /// The backend's own message for the refusal.
  final String message;

  /// Refusals so far, counting this one.
  final int refusalCount;

  /// The number of refusals at which the save is removed from the queue.
  final int maxRefusals;

  const SyncRefusal({
    required this.description,
    required this.message,
    required this.refusalCount,
    required this.maxRefusals,
  });

  /// Whether this refusal removed the save from the queue.
  bool get removed => refusalCount >= maxRefusals;

  /// The text for the notification bell.
  String get notificationMessage {
    if (removed) {
      return 'Removed after the server refused it $refusalCount times: '
          '$message. Enter it again if it is still needed.';
    }
    return 'Refused by the server ($refusalCount of $maxRefusals; removed at '
        '$maxRefusals): $message';
  }
}
