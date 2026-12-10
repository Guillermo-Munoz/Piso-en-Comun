import 'package:piso_en_comun/features/admin/domain/admin.dart';
import 'package:piso_en_comun/features/admin/domain/admin_repository.dart';
import 'package:piso_en_comun/features/invoices/domain/invoice.dart';

/// In-memory [AdminRepository] that applies moderation to its lists and
/// logs it like the server does.
class FakeAdminRepository implements AdminRepository {
  FakeAdminRepository({
    this.admin = false,
    List<AdminUser>? users,
    List<AdminFlat>? flats,
    this.invoiceList = const [],
  }) : _users = [...?users],
       _flats = [...?flats];

  final List<AdminInvoice> invoiceList;

  @override
  Future<List<AdminInvoice>> invoices() async => invoiceList;

  bool admin;
  final List<AdminUser> _users;
  final List<AdminFlat> _flats;
  final List<AuditEntry> _log = [];
  Object? actionError;

  @override
  Future<bool> isAdmin() async => admin;

  @override
  Future<AdminStats> stats() async => AdminStats(
    usersTotal: _users.length,
    usersNew30d: 6,
    usersNewPrev30d: 4,
    usersBlocked: _users.where((u) => u.isBlocked).length,
    flatsTotal: _flats.length,
    flatsActive: 3,
    flatsUpcoming: 1,
    flatsArchived: 1,
    issuesOpen: 2,
    expensesTotal: 135,
    expensesMonthCents: 45000,
    expensesPrevMonthCents: 50000,
    signupsByMonth: [
      for (var i = 0; i < 12; i++) MonthValue(DateTime(2026, i + 1), i),
    ],
    expensesByMonth: [
      for (var i = 0; i < 12; i++) MonthValue(DateTime(2026, i + 1), i * 1000),
    ],
  );

  @override
  Future<List<AdminUser>> users() async => [..._users];

  @override
  Future<List<AdminFlat>> flats() async => [..._flats];

  @override
  Future<List<AuditEntry>> auditLog() async => _log.reversed.toList();

  @override
  Future<void> setUserBlocked(String userId, {required bool blocked}) async {
    if (actionError case final error?) throw error;
    final i = _users.indexWhere((u) => u.id == userId);
    _users[i] = _users[i].copyWith(isBlocked: blocked);
    _audit(blocked ? 'block_user' : 'unblock_user', _users[i].displayName);
  }

  bool hasUser(String id) => _users.any((u) => u.id == id);

  @override
  Future<void> deleteUser(String userId) async {
    if (actionError case final error?) throw error;
    final user = this.user(userId);
    _users.remove(user);
    _audit('delete_user', user.displayName);
  }

  @override
  Future<void> setFlatArchived(String flatId, {required bool archived}) async {
    if (actionError case final error?) throw error;
    final i = _flats.indexWhere((f) => f.id == flatId);
    _flats[i] = _flats[i].copyWith(isArchived: archived);
    _audit(archived ? 'archive_flat' : 'reopen_flat', _flats[i].title);
  }

  @override
  Future<void> deleteFlat(String flatId) async {
    if (actionError case final error?) throw error;
    final flat = this.flat(flatId)!;
    _flats.remove(flat);
    _audit('delete_flat', flat.title);
  }

  void _audit(String action, String label) => _log.add(
    AuditEntry(
      at: DateTime(2026, 12, 10, 9, 30),
      actorName: 'Administración',
      action: action,
      targetLabel: label,
    ),
  );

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
  lastSignInAt: DateTime(2026, 12, 1),
  isBlocked: false,
  isAdmin: false,
  flatCount: 2,
);

final marcosUser = AdminUser(
  id: 'marcos',
  displayName: 'Marcos',
  email: 'marcos@test.local',
  createdAt: DateTime(2026, 9, 3),
  isBlocked: true,
  isAdmin: false,
  flatCount: 1,
);

final malasana = AdminFlat(
  id: 'malasana',
  title: 'Piso Malasaña',
  ownerName: 'Paula',
  memberCount: 6,
  expenseCount: 25,
  expenseCents: 123456,
  startDate: DateTime(2026, 9, 1),
  endDate: DateTime(2027, 6, 30),
  isArchived: false,
  createdAt: DateTime(2026, 9, 3),
);

final oviedo = AdminFlat(
  id: 'oviedo',
  title: 'Piso en Oviedo',
  ownerName: 'Paula',
  memberCount: 6,
  expenseCount: 81,
  expenseCents: 400000,
  startDate: DateTime(2025, 9, 1),
  endDate: DateTime(2026, 6, 30),
  isArchived: true,
  createdAt: DateTime(2025, 9, 1),
);

final paulaInvoice = AdminInvoice(
  id: 'in_2',
  number: 'PEC-0002',
  userName: 'Paula',
  userEmail: 'paula@test.local',
  status: InvoiceStatus.paid,
  totalCents: 100,
  issuedAt: DateTime(2026, 12, 1),
  pdfUrl: Uri.parse('https://pay.stripe.com/invoice/2/pdf'),
  emailedAt: DateTime(2026, 12, 1, 10),
);

final anaInvoice = AdminInvoice(
  id: 'in_1',
  number: 'PEC-0001',
  userName: 'Cuenta eliminada',
  status: InvoiceStatus.open,
  totalCents: 100,
  issuedAt: DateTime(2026, 11, 1),
);
