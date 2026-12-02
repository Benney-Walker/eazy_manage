import 'package:flutter/widgets.dart';

import 'auth_status.dart';
import 'session.dart';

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
