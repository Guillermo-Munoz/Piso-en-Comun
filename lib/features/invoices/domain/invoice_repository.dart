import 'invoice.dart';

abstract interface class InvoiceRepository {
  /// The signed-in user's invoices, newest first.
  Future<List<Invoice>> mine();
}
