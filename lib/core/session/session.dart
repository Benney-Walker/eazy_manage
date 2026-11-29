import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../api/api_providers.dart';
import '../cache/reference_cache.dart';
import '../navigation/nav_item.dart';
import '../notification/notifications.dart';
import '../../features/auth/data/auth_repository.dart';

/// The signed-in user's identity, as the shell needs it.
@immutable
class Session {
  final String fullName;
  final String organizationName;

  final List<AppRole> roles;

  final AppRole role;

  const Session({
    required this.fullName,
    required this.organizationName,
    required this.roles,
    required this.role,
  });

  /// Initials for the avatar (e.g. "Gertrude Ayensu" -> "GA").
  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first).toUpperCase();
  }

  bool get hasMultipleRoles => roles.length > 1;

  Session copyWith({AppRole? role}) => Session(
    fullName: fullName,
    organizationName: organizationName,
    roles: roles,
    role: role ?? this.role,
  );
}

/// The three states the app can be in with respect to authentication.
enum AuthStatus { unknown, authenticated, unauthenticated }

/// Immutable auth state: a status plus (when authenticated) the [Session].
@immutable
class AuthState {
  final AuthStatus status;
  final Session? session;

  const AuthState._(this.status, this.session);

  const AuthState.unknown() : this._(AuthStatus.unknown, null);
  const AuthState.unauthenticated() : this._(AuthStatus.unauthenticated, null);
  const AuthState.authenticated(Session session)
      : this._(AuthStatus.authenticated, session);

  bool get isAuthenticated => status == AuthStatus.authenticated;
}

class AuthController extends Notifier<AuthState> {
  late final AuthRepository _repo;
  late final ApiClient _api;

  @override
  AuthState build() {
    _api = ref.read(apiClientProvider);
    final storage = ref.read(tokenStorageProvider);
    _repo = AuthRepository(_api, storage);

    _api.onUnauthorized = _onUnauthorized;

    _api.onTokenRefreshed = (_) {};

    _restore();
    return const AuthState.unknown();
  }

  Future<void> _restore() async {
    final stored = await _repo.restore();
    if (stored == null) {
      state = const AuthState.unauthenticated();
      return;
    }

    // Prime the client. The access token may be expired — that's fine; the
    // refresh token is what keeps the session alive across restarts.
    _api.setCredentials(
      token: stored.token,
      refreshToken: stored.refreshToken,
    );

    if (stored.refreshToken.isNotEmpty) {
      // Proactively renew the access token so we open straight to the
      // dashboard with a valid token in hand.
      final result = await _api.refreshNow();
      if (result.outcome == TokenRefreshOutcome.rejected) {
        // The refresh token itself was rejected (401) — a genuinely dead
        // session. This is one of the only two cases that clears stored auth
        // (the other being an explicit sign-out).
        _api.clearCredentials();
        await _repo.signOut();
        await _clearLocalState();
        state = const AuthState.unauthenticated();
        return;
      }
      // refreshed → we hold a fresh access token.
      // unavailable (offline / transient) → stay signed in; nothing cleared.

    } else if (stored.token.isEmpty) {
      // No refresh token and no access token — nothing to sustain the session.
      state = const AuthState.unauthenticated();
      return;
    }

    final session = _sessionFromStored(stored);
    if (session == null) {
      // Nothing stored that this app can open. Show the login screen, but
      // leave storage alone: stored auth is cleared only by an explicit
      // sign-out or a rejected refresh token. The next login overwrites it.
      _api.clearCredentials();
      state = const AuthState.unauthenticated();
      return;
    }
    state = AuthState.authenticated(session);
  }

  Future<String?> login({
    required String staffId,
    required String password,
  }) async {
    try {
      final res = await _repo.login(staffId: staffId, password: password);

      _api.setCredentials(
        token: res.authToken,
        refreshToken: res.refreshToken,
      );

      // The repository has already refused accounts with no known role.
      final roles = AppRole.parseAll(res.roles);
      if (roles.isEmpty) {
        _api.clearCredentials();
        return 'Your account has no role this app can open. Contact your administrator.';
      }
      // Re-read the persisted active role to mirror repo's selection.
      final storedActive = await ref.read(tokenStorageProvider).activeRole;
      final active = AppRole.fromBackend(storedActive) ?? roles.first;

      state = AuthState.authenticated(Session(
        fullName: res.staffName,
        organizationName: res.institutionName,
        roles: roles,
        role: roles.contains(active) ? active : roles.first,
      ));
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  /// Switch the active role (for users who hold more than one).
  Future<void> switchRole(AppRole role) async {
    final current = state.session;
    if (current == null || !current.roles.contains(role)) return;
    await _repo.setActiveRole(role.backendValue);
    state = AuthState.authenticated(current.copyWith(role: role));
  }

  Future<void> signOut() async {
    _api.clearCredentials();
    await _repo.signOut();
    await _clearLocalState();
    state = const AuthState.unauthenticated();
  }

  /// Drops per-user, per-institution local state when stored auth is cleared,
  /// so the next person to sign in on this machine doesn't see the previous
  /// user's notifications or another institution's cached classes/terms.
  ///
  /// The offline outbox is deliberately NOT cleared: it may hold unsynced
  /// payments, which must never be dropped silently. Settings warns before
  /// signing out while changes are pending.
  Future<void> _clearLocalState() async {
    ref.read(notificationsProvider.notifier).clearAll();
    await ref.read(referenceCacheProvider).clearAll();
  }

  void _onUnauthorized(bool refreshTokenRejected) {

    _api.clearCredentials();
    if (refreshTokenRejected) {
      _repo.signOut();
      _clearLocalState();
    }
    state = const AuthState.unauthenticated();
  }

  /// The session to restore, or null when the stored roles hold nothing
  /// this app knows.
  Session? _sessionFromStored(dynamic stored) {
    final roles = AppRole.parseAll(stored.roles as List<String>);
    final active = AppRole.fromBackend(stored.activeRole as String?);
    final all = roles.isNotEmpty ? roles : [if (active != null) active];
    if (all.isEmpty) return null;
    return Session(
      fullName: stored.staffName as String,
      organizationName: stored.institutionName as String,
      roles: all,
      role: active != null && all.contains(active) ? active : all.first,
    );
  }
}

final authProvider =
NotifierProvider<AuthController, AuthState>(AuthController.new);

/// The auth repository, for the pre-login flows (subscription, enrollment)
/// that run outside the authenticated session.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.read(apiClientProvider),
    ref.read(tokenStorageProvider),
  );
});

/// Convenience: the current [Session] (or null if not authenticated).
final sessionProvider = Provider<Session?>((ref) {
  return ref.watch(authProvider).session;
});