/// A Premium subscription invoice issued by Stripe. Read-only in the app:
/// issued invoices are never changed or deleted.
///
/// Its label in words lives in the presentation layer
/// (`invoiceStatusLabel`), in the app's language.
enum InvoiceStatus {
  open,
  paid,
  voided,
  uncollectible;

  static InvoiceStatus fromName(String name) => switch (name) {
    'paid' => paid,
    'void' => voided,
    'uncollectible' => uncollectible,
    _ => open,
  };
}

class Invoice {
  const Invoice({
    required this.id,
    required this.number,
    required this.status,
    required this.totalCents,
    required this.issuedAt,
    this.pdfUrl,
    this.hostedUrl,
  });

  factory Invoice.fromRow(Map<String, dynamic> row) => Invoice(
    id: row['id'] as String,
    number: row['number'] as String,
    status: InvoiceStatus.fromName(row['status'] as String),
    totalCents: (row['total_cents'] as num).toInt(),
    issuedAt: DateTime.parse(row['issued_at'] as String).toLocal(),
    pdfUrl: _uri(row['pdf_url']),
    hostedUrl: _uri(row['hosted_url']),
  );

  final String id;
  final String number;
  final InvoiceStatus status;
  final int totalCents;
  final DateTime issuedAt;

  /// The PDF Stripe renders; null until Stripe has it.
  final Uri? pdfUrl;

  /// Stripe's page for the invoice.
  final Uri? hostedUrl;

  static Uri? _uri(Object? value) =>
      value is String && value.isNotEmpty ? Uri.tryParse(value) : null;
}
