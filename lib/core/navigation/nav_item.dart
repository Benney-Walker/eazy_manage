import 'package:flutter/material.dart';

@immutable
class NavItem {
  /// Stable id — also used as the go_router path (e.g. 'dashboard').
  final String id;
  final String label;
  final IconData icon;

  /// Roles permitted to see this item. Empty = everyone.
  final Set<AppRole> roles;

  const NavItem({
    required this.id,
    required this.label,
    required this.icon,
    this.roles = const {},
  });

  bool availableFor(AppRole role) => roles.isEmpty || roles.contains(role);

  /// Route path with leading slash.
  String get path => '/$id';
}

/// A titled group of nav items (OPERATIONS, RECORDS, …).
@immutable
class NavSection {
  final String title;
  final List<NavItem> items;

  const NavSection({required this.title, required this.items});
}

/// The five roles from the backend. `label` is the display form used in the
/// user footer and role-related UI.
enum AppRole {
  principal('Principal'),
  administrator('Administrator'),
  accountant('Accountant'),
  teachingStaff('Teaching Staff');

  final String label;
  const AppRole(this.label);

  /// The backend enum string form (e.g. AppRole.teachingStaff -> "TEACHING_STAFF").
  String get backendValue => switch (this) {
        AppRole.principal => 'PRINCIPAL',
        AppRole.administrator => 'ADMINISTRATOR',
        AppRole.accountant => 'ACCOUNTANT',
        AppRole.teachingStaff => 'TEACHING_STAFF',
      };

  /// Parse a backend role string (e.g. "TEACHING_STAFF") into an [AppRole],
  /// or null when this app doesn't know it. An unknown role grants nothing:
  /// it used to fall through to teaching staff, which opened screens the
  /// account was never given.
  static AppRole? fromBackend(String? raw) =>
      switch (raw?.toUpperCase().trim()) {
        'PRINCIPAL' => AppRole.principal,
        'ADMINISTRATOR' => AppRole.administrator,
        'ACCOUNTANT' => AppRole.accountant,
        'TEACHING_STAFF' => AppRole.teachingStaff,
        _ => null,
      };

  /// The roles in [raws] this app knows, in their original order, without
  /// duplicates. Unknown values are dropped.
  static List<AppRole> parseAll(Iterable<String?> raws) =>
      raws.map(fromBackend).whereType<AppRole>().toSet().toList();
}
