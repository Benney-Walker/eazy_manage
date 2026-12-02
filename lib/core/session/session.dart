import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_providers.dart';
import '../navigation/nav_item.dart';
import '../../features/auth/data/auth_repository.dart';
import 'auth_controller.dart';
import 'auth_state.dart';

export 'auth_controller.dart';
export 'auth_state.dart';
export 'auth_status.dart';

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
