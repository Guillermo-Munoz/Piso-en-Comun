import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/supabase_invoice_repository.dart';
import '../domain/invoice.dart';
import '../domain/invoice_repository.dart';

final invoiceRepositoryProvider = Provider<InvoiceRepository>(
  (ref) => SupabaseInvoiceRepository(Supabase.instance.client),
);

final myInvoicesProvider = FutureProvider.autoDispose<List<Invoice>>((ref) {
  ref.watch(currentUserProvider);
  return ref.watch(invoiceRepositoryProvider).mine();
});
