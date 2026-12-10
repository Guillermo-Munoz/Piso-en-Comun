import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/error_view.dart';
import '../../../core/money/money.dart';
import '../../documents/presentation/documents_providers.dart';
import '../domain/invoice.dart';
import 'invoice_providers.dart';

final _date = DateFormat('dd/MM/yyyy');

/// The user's Premium invoices: each one opens Stripe's page, and the
/// download button opens its PDF.
class InvoicesScreen extends ConsumerWidget {
  const InvoicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoices = ref.watch(myInvoicesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Mis facturas')),
      body: switch (invoices) {
        AsyncData(:final value) => RefreshIndicator(
          onRefresh: () => ref.refresh(myInvoicesProvider.future),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Te enviamos cada factura por correo cuando se paga. '
                    'Aquí las tienes todas.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  if (value.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Text(
                        'Todavía no tienes facturas. Aparecerán aquí cuando '
                        'pagues la suscripción Premium.',
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    for (final invoice in value) _InvoiceTile(invoice),
                ],
              ),
            ),
          ),
        ),
        AsyncError(:final error) => ErrorView(
          error: error,
          onRetry: () => ref.invalidate(myInvoicesProvider),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _InvoiceTile extends ConsumerWidget {
  const _InvoiceTile(this.invoice);

  final Invoice invoice;

  Future<void> _open(BuildContext context, WidgetRef ref, Uri url) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(urlOpenerProvider).open(url);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(userMessageFor(error))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final paid = invoice.status == InvoiceStatus.paid;
    final hosted = invoice.hostedUrl;
    final pdf = invoice.pdfUrl;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.receipt_long_outlined),
      title: Text('Factura ${invoice.number}'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${_date.format(invoice.issuedAt)} · '
            '${formatCents(invoice.totalCents)}',
          ),
          Text(
            invoice.status.label,
            style: TextStyle(
              color: paid ? colors.primary : colors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      onTap: hosted == null ? null : () => _open(context, ref, hosted),
      trailing: pdf == null
          ? null
          : IconButton(
              tooltip: 'Descargar PDF',
              icon: const Icon(Icons.download_outlined),
              onPressed: () => _open(context, ref, pdf),
            ),
    );
  }
}
