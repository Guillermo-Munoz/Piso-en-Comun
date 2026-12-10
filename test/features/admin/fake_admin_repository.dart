import 'package:piso_en_comun/features/admin/domain/admin.dart';
import 'package:piso_en_comun/features/admin/domain/admin_repository.dart';

/// In-memory [AdminRepository] that applies moderation to its lists.
class FakeAdminRepository implements AdminRepository {
  FakeAdminRepository({
    this.admin = false,
    List<AdminUser>? users,
    List<AdminFlat>? flats,
  }) : _users = [...?users],
       _flats = [...?flats];

  bool admin;
  final List<AdminUser> _users;
  final List<AdminFlat> _flats;
  Object? actionError;

  @override
  Future<bool> isAdmin() async => admin;

  @override
  Future<AdminOverview> overview() async => AdminOverview(
    users: _users.length,
    blockedUsers: _users.where((u) => u.isBlocked).length,
    flats: _flats.length,
    archivedFlats: _flats.where((f) => f.isArchived).length,
    expenses: 42,
  );

  @override
  Future<List<AdminUser>> users() async => [..._users];

  @override
  Future<List<AdminFlat>> flats() async => [..._flats];

  @override
  Future<void> setUserBlocked(String userId, {required bool blocked}) async {
    if (actionError case final error?) throw error;
    final i = _users.indexWhere((u) => u.id == userId);
    final u = _users[i];
    _users[i] = AdminUser(
      id: u.id,
      displayName: u.displayName,
      email: u.email,
      createdAt: u.createdAt,
      isBlocked: blocked,
      isAdmin: u.isAdmin,
      flatCount: u.flatCount,
    );
  }

  @override
  Future<void> setFlatArchived(String flatId, {required bool archived}) async {
    if (actionError case final error?) throw error;
    final i = _flats.indexWhere((f) => f.id == flatId);
    final f = _flats[i];
    _flats[i] = AdminFlat(
      id: f.id,
      title: f.title,
      ownerName: f.ownerName,
      memberCount: f.memberCount,
      isArchived: archived,
      createdAt: f.createdAt,
    );
  }

  @override
  Future<void> deleteFlat(String flatId) async {
    if (actionError case final error?) throw error;
    _flats.removeWhere((f) => f.id == flatId);
  }

  AdminUser user(String id) => _users.firstWhere((u) => u.id == id);
  AdminFlat? flat(String id) => _flats.where((f) => f.id == id).firstOrNull;
}

final adminUser = AdminUser(
  id: 'admin',
  displayName: 'Dueño de la app',
  email: 'admin@test.local',
  createdAt: DateTime(2026, 9, 1),
  isBlocked: false,
  isAdmin: true,
  flatCount: 0,
);

final anaUser = AdminUser(
  id: 'ana',
  displayName: 'Ana',
  email: 'ana@test.local',
  createdAt: DateTime(2026, 9, 2),
  isBlocked: false,
  isAdmin: false,
  flatCount: 2,
);

final malasana = AdminFlat(
  id: 'malasana',
  title: 'Piso Malasaña',
  ownerName: 'Paula',
  memberCount: 6,
  isArchived: false,
  createdAt: DateTime(2026, 9, 3),
);
