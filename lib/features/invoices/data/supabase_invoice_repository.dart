import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/invoice.dart';
import '../domain/invoice_repository.dart';

/// Row level security returns only the caller's own invoices.
class SupabaseInvoiceRepository implements InvoiceRepository {
  SupabaseInvoiceRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<Invoice>> mine() async {
    final rows = await _client
        .from('invoices')
        .select(
          'id, number, status, total_cents, issued_at, pdf_url, hosted_url',
        )
        .order('issued_at', ascending: false);
    return rows.map(Invoice.fromRow).toList();
  }
}
