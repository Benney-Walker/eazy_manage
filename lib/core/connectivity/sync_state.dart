import 'sync_phase.dart';

/// A snapshot of sync state for the UI.
class SyncState {
  final SyncPhase phase;
  final int pending;

  /// Entries the server rejected outright (4xx) on the last drain. They stay
  /// queued — nothing is dropped silently — but no longer block later writes.
  final int rejected;
  final DateTime? lastSyncedAt;
  final String? lastError;

  const SyncState({
    required this.phase,
    required this.pending,
    this.rejected = 0,
    this.lastSyncedAt,
    this.lastError,
  });

  const SyncState.initial()
      : phase = SyncPhase.idle,
        pending = 0,
        rejected = 0,
        lastSyncedAt = null,
        lastError = null;

  SyncState copyWith({
    SyncPhase? phase,
    int? pending,
    int? rejected,
    DateTime? lastSyncedAt,
    String? lastError,
    bool clearError = false,
  }) =>
      SyncState(
        phase: phase ?? this.phase,
        pending: pending ?? this.pending,
        rejected: rejected ?? this.rejected,
        lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
        lastError: clearError ? null : (lastError ?? this.lastError),
      );
}
