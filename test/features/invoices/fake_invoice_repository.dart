import 'package:piso_en_comun/features/invoices/domain/invoice.dart';
import 'package:piso_en_comun/features/invoices/domain/invoice_repository.dart';

class FakeInvoiceRepository implements InvoiceRepository {
  FakeInvoiceRepository([this.invoices = const []]);

  final List<Invoice> invoices;

  @override
  Future<List<Invoice>> mine() async => invoices;
}

final december = Invoice(
  id: 'in_2',
  number: 'PEC-0002',
  status: InvoiceStatus.paid,
  totalCents: 100,
  issuedAt: DateTime(2026, 12, 1),
  pdfUrl: Uri.parse('https://pay.stripe.com/invoice/2/pdf'),
  hostedUrl: Uri.parse('https://invoice.stripe.com/i/2'),
);

final november = Invoice(
  id: 'in_1',
  number: 'PEC-0001',
  status: InvoiceStatus.open,
  totalCents: 100,
  issuedAt: DateTime(2026, 11, 1),
);
