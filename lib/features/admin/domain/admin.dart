/// Totals for the app administrator's overview.
class AdminOverview {
  const AdminOverview({
    required this.users,
    required this.blockedUsers,
    required this.flats,
    required this.archivedFlats,
    required this.expenses,
  });

  final int users;
  final int blockedUsers;
  final int flats;
  final int archivedFlats;
  final int expenses;
}

/// An account as the administrator sees it.
class AdminUser {
  const AdminUser({
    required this.id,
    required this.displayName,
    required this.email,
    required this.createdAt,
    required this.isBlocked,
    required this.isAdmin,
    required this.flatCount,
  });

  final String id;
  final String displayName;
  final String email;
  final DateTime createdAt;
  final bool isBlocked;
  final bool isAdmin;
  final int flatCount;
}

/// A flat as the administrator sees it.
class AdminFlat {
  const AdminFlat({
    required this.id,
    required this.title,
    required this.ownerName,
    required this.memberCount,
    required this.isArchived,
    required this.createdAt,
  });

  final String id;
  final String title;

  /// Null when the flat has no owner left.
  final String? ownerName;
  final int memberCount;
  final bool isArchived;
  final DateTime createdAt;
}
