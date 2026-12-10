import '../../invoices/domain/invoice.dart';

/// Figures for the administrator's overview.
class AdminStats {
  const AdminStats({
    required this.usersTotal,
    required this.usersNew30d,
    required this.usersNewPrev30d,
    required this.usersBlocked,
    required this.flatsTotal,
    required this.flatsActive,
    required this.flatsUpcoming,
    required this.flatsArchived,
    required this.issuesOpen,
    required this.expensesTotal,
    required this.expensesMonthCents,
    required this.expensesPrevMonthCents,
    required this.signupsByMonth,
    required this.expensesByMonth,
  });

  final int usersTotal;
  final int usersNew30d;
  final int usersNewPrev30d;
  final int usersBlocked;
  final int flatsTotal;
  final int flatsActive;
  final int flatsUpcoming;
  final int flatsArchived;
  final int issuesOpen;
  final int expensesTotal;
  final int expensesMonthCents;
  final int expensesPrevMonthCents;

  /// New accounts per month, oldest first, the last twelve months.
  final List<MonthValue> signupsByMonth;

  /// Expense amount in cents per month, oldest first, the last twelve months.
  final List<MonthValue> expensesByMonth;
}

/// One month and its value: a count or an amount in cents.
class MonthValue {
  const MonthValue(this.month, this.value);

  final DateTime month;
  final int value;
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
    this.lastSignInAt,
  });

  final String id;
  final String displayName;
  final String email;
  final DateTime createdAt;

  /// Null when the account never signed in.
  final DateTime? lastSignInAt;
  final bool isBlocked;
  final bool isAdmin;
  final int flatCount;

  AdminUser copyWith({bool? isBlocked}) => AdminUser(
    id: id,
    displayName: displayName,
    email: email,
    createdAt: createdAt,
    lastSignInAt: lastSignInAt,
    isBlocked: isBlocked ?? this.isBlocked,
    isAdmin: isAdmin,
    flatCount: flatCount,
  );
}

/// Where a flat is in its life, as the administrator filters it.
enum AdminFlatState { active, upcoming, archived }

/// A flat as the administrator sees it.
class AdminFlat {
  const AdminFlat({
    required this.id,
    required this.title,
    required this.ownerName,
    required this.memberCount,
    required this.isArchived,
    required this.createdAt,
    required this.startDate,
    required this.endDate,
    this.expenseCount = 0,
    this.expenseCents = 0,
  });

  final String id;
  final String title;

  /// Null when the flat has no owner left.
  final String? ownerName;
  final int memberCount;
  final int expenseCount;
  final int expenseCents;
  final DateTime startDate;
  final DateTime endDate;
  final bool isArchived;
  final DateTime createdAt;

  AdminFlatState stateOn(DateTime today) => isArchived
      ? AdminFlatState.archived
      : startDate.isAfter(today)
      ? AdminFlatState.upcoming
      : AdminFlatState.active;

  AdminFlat copyWith({bool? isArchived}) => AdminFlat(
    id: id,
    title: title,
    ownerName: ownerName,
    memberCount: memberCount,
    expenseCount: expenseCount,
    expenseCents: expenseCents,
    startDate: startDate,
    endDate: endDate,
    isArchived: isArchived ?? this.isArchived,
    createdAt: createdAt,
  );
}

/// One moderation action in the audit log.
class AuditEntry {
  const AuditEntry({
    required this.at,
    required this.actorName,
    required this.action,
    required this.targetLabel,
  });

  final DateTime at;

  /// Null when the admin's account was deleted.
  final String? actorName;

  /// block_user, unblock_user, archive_flat, reopen_flat or delete_flat.
  final String action;
  final String targetLabel;
}

/// Any user's invoice, as the admin sees it.
class AdminInvoice {
  const AdminInvoice({
    required this.id,
    required this.number,
    required this.userName,
    required this.status,
    required this.totalCents,
    required this.issuedAt,
    this.userEmail,
    this.pdfUrl,
    this.hostedUrl,
    this.emailedAt,
  });

  factory AdminInvoice.fromRow(Map<String, dynamic> row) => AdminInvoice(
    id: row['id'] as String,
    number: row['number'] as String,
    userName: row['user_name'] as String,
    userEmail: row['user_email'] as String?,
    status: InvoiceStatus.fromName(row['status'] as String),
    totalCents: (row['total_cents'] as num).toInt(),
    issuedAt: DateTime.parse(row['issued_at'] as String).toLocal(),
    pdfUrl: _uri(row['pdf_url']),
    hostedUrl: _uri(row['hosted_url']),
    emailedAt: switch (row['emailed_at']) {
      final String at => DateTime.parse(at).toLocal(),
      _ => null,
    },
  );

  final String id;
  final String number;
  final String userName;

  /// Null once the account was deleted: the invoice outlives it.
  final String? userEmail;
  final InvoiceStatus status;
  final int totalCents;
  final DateTime issuedAt;
  final Uri? pdfUrl;
  final Uri? hostedUrl;
  final DateTime? emailedAt;

  static Uri? _uri(Object? value) =>
      value is String && value.isNotEmpty ? Uri.tryParse(value) : null;
}
