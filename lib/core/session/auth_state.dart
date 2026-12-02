import 'package:flutter/widgets.dart';

import 'auth_status.dart';
import 'session.dart';

/// Immutable auth state: a status plus (when authenticated) the [Session].
@immutable
class AuthState {
  final AuthStatus status;
  final Session? session;

  /// Why the user is on the login screen, when the app signed them out (the
  /// backend's message, e.g. "Session expired. Login again"). Null after a
  /// normal start or an explicit sign-out.
  final String? notice;

  const AuthState._(this.status, this.session, [this.notice]);

  const AuthState.unknown() : this._(AuthStatus.unknown, null);
  const AuthState.unauthenticated({String? notice})
      : this._(AuthStatus.unauthenticated, null, notice);
  const AuthState.authenticated(Session session)
      : this._(AuthStatus.authenticated, session);

  bool get isAuthenticated => status == AuthStatus.authenticated;
}
