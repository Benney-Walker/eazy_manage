import 'dart:async';

import '../api/api_client.dart';
import '../logging/app_logger.dart';
import 'connectivity_service.dart';
import 'outbox.dart';
import 'sync_phase.dart';
import 'sync_state.dart';

export 'sync_phase.dart';
export 'sync_state.dart';

/// Drains the [Outbox] against the API. Draining happens:
///  - automatically when connectivity transitions to online, and
///  - manually via [drainNow] (the "Sync now" button in Settings).
///
/// The engine reports progress through an [onState] stream so the UI can show
/// syncing / pending count / last error without owning any of this logic.
class SyncEngine {
  final ApiClient _api;
  final Outbox _outbox;

  final _stateController = StreamController<SyncState>.broadcast();
  SyncState _state = const SyncState.initial();

  bool _draining = false;

  /// Entries being sent by [submit] right now. A drain that runs meanwhile
  /// skips them, so a save is never sent twice.
  final _sending = <String>{};

  /// Entries already reported through [onRefused], so a refusal that repeats
  /// on every drain is announced once per app run.
  final _reportedRefusals = <String>{};

  /// Called when a drain finds that the server refused a queued entry (e.g. a
  /// payment queued offline that the server rejects later). Gets the entry's
  /// description and the backend's message. The app shows it in the
  /// notification bell; Settings → Sync shows it too.
  void Function(String description, String message)? onRefused;

  SyncEngine(this._api, this._outbox) {
    _state = _state.copyWith(pending: _outbox.pendingCount);
    // Keep the pending count fresh as repositories enqueue writes.
    _outbox.pendingCountStream.listen((count) {
      _update(_state.copyWith(pending: count));
    });
  }

  Stream<SyncState> get onState => _stateController.stream;
  SyncState get state => _state;

  /// Called by the connectivity binding when the network status changes.
  void onNetworkStatus(NetworkStatus status) {
    if (status == NetworkStatus.online) {
      // Fire-and-forget; draining guards against re-entry.
      drainNow();
    }
  }

  /// Saves [entry] to the queue and, when [sendNow] is true (the app is
  /// online), sends it straight away so the user learns the outcome on the
  /// spot. Returns true when the server accepted it, false when it is left
  /// queued for a later sync (offline, or the server couldn't be reached).
  ///
  /// When the server refuses it (a 4xx such as "Term fees not added"), the
  /// entry is removed and the [ApiException] is rethrown, so the screen shows
  /// the backend's message. Nothing is kept: the user fixes the problem and
  /// saves again, and a refused copy can never go through later as a
  /// duplicate (Ben, 2026-12-02).
  Future<bool> submit(OutboxEntry entry, {required bool sendNow}) async {
    if (!sendNow) {
      await _outbox.enqueue(entry);
      return false;
    }
    _sending.add(entry.id);
    try {
      // Queued first, so a crash mid-request still keeps the save.
      await _outbox.enqueue(entry);
      try {
        await _replay(entry);
      } on ApiException catch (e) {
        if (isTransientFailure(e)) {
          AppLog.w('sync', 'Kept "${entry.description}" queued', e.message);
          return false;
        }
        await _outbox.remove(entry.id);
        AppLog.w('sync', 'Server refused "${entry.description}" '
            '(${e.statusCode ?? e.kind.name}) — not saved', e.message);
        rethrow;
      } catch (e) {
        AppLog.e('sync', 'Unexpected error sending "${entry.description}" — '
            'kept queued', e.toString());
        return false;
      }
      await _outbox.remove(entry.id);
      _update(_state.copyWith(lastSyncedAt: DateTime.now()));
      return true;
    } finally {
      _sending.remove(entry.id);
    }
  }

  /// Attempt to send every queued write. Safe to call repeatedly and while a
  /// drain is already in progress (the second call is ignored).
  ///
  /// Failures are split in two:
  ///  - transient (offline, timeout, 5xx, session/refresh trouble): stop the
  ///    drain so we don't hammer a down server; everything stays queued.
  ///  - permanent (the server answered 4xx — validation, conflict, forbidden,
  ///    not found): keep the entry queued so nothing is lost silently, record
  ///    it as rejected, and carry on with the rest. One bad record must not
  ///    block every payment queued after it.
  Future<void> drainNow() async {
    if (_draining) return;
    final entries = await _outbox.pending();
    if (entries.isEmpty) {
      _update(_state.copyWith(
          phase: SyncPhase.idle, rejected: 0, clearError: true));
      return;
    }

    _draining = true;
    _update(_state.copyWith(phase: SyncPhase.syncing, clearError: true));

    var stopped = false;
    var rejected = 0;
    String? firstError;

    try {
      for (final entry in entries) {
        if (_sending.contains(entry.id)) continue;
        try {
          await _replay(entry);
          await _outbox.remove(entry.id);
        } on ApiException catch (e) {
          if (isTransientFailure(e)) {
            stopped = true;
            firstError ??= e.message;
            AppLog.w('sync', 'Sync paused at "${entry.description}"', e.message);
            break;
          }
          rejected++;
          firstError ??= '${entry.description}: ${e.message}';
          AppLog.w('sync', 'Server rejected "${entry.description}" '
              '(${e.statusCode ?? e.kind.name}) — kept in queue', e.message);
          if (_reportedRefusals.add(entry.id)) {
            onRefused?.call(entry.description, e.message);
          }
        } catch (e) {
          stopped = true;
          firstError ??= 'Unexpected error while syncing.';
          AppLog.e('sync', 'Unexpected error at "${entry.description}"',
              e.toString());
          break;
        }
      }
    } finally {
      _draining = false;
    }

    final pending = (await _outbox.pending()).length;

    if (stopped || rejected > 0) {
      _update(_state.copyWith(
        phase: SyncPhase.error,
        pending: pending,
        rejected: rejected,
        lastError: rejected > 0 && !stopped
            ? '$rejected change(s) were rejected by the server and remain '
                'queued. First: $firstError'
            : firstError,
      ));
    } else {
      _update(_state.copyWith(
        phase: SyncPhase.idle,
        pending: pending,
        rejected: 0,
        lastSyncedAt: DateTime.now(),
        clearError: true,
      ));
    }
  }

  /// Whether [e] is worth retrying later (as opposed to a permanent rejection
  /// of this particular request).
  static bool isTransientFailure(ApiException e) {
    final code = e.statusCode;
    return switch (e.kind) {
      ApiFailureKind.network ||
      ApiFailureKind.server ||
      ApiFailureKind.unauthorized =>
        true,
      ApiFailureKind.forbidden => false,
      // No status = transport-level oddity; 408/429 = try again later;
      // any other 4xx is a permanent rejection of this request.
      ApiFailureKind.unknown =>
        code == null || code == 408 || code == 429 || code < 400 || code >= 500,
    };
  }

  Future<void> _replay(OutboxEntry entry) async {
    switch (entry.method) {
      case OutboxMethod.post:
        await _api.post(entry.path, body: entry.body);
      case OutboxMethod.put:
        await _api.put(entry.path, body: entry.body);
      case OutboxMethod.delete:
        await _api.delete(entry.path);
    }
  }

  void _update(SyncState next) {
    _state = next;
    if (!_stateController.isClosed) _stateController.add(next);
  }

  void dispose() => _stateController.close();
}
