import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/error_view.dart';
import '../../../core/money/money.dart';
import '../../../l10n/l10n.dart';
import '../../documents/presentation/documents_providers.dart';
import '../domain/invoice.dart';
import 'invoice_labels.dart';
import 'invoice_providers.dart';

/// "01/12/2026" ("Dec 1, 2026" in English). Never formats without an
/// explicit locale: that makes intl adopt the system locale as its default,
/// which would switch the app to English. The Spanish form is all digits, so
/// it needs no locale data.
String _date(DateTime date) {
  if (isEnglishChosen) return DateFormat('MMM d, y', formatLocale).format(date);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year}';
}

/// The user's Premium invoices: each one opens Stripe's page, and the
/// download button opens its PDF.
class InvoicesScreen extends ConsumerWidget {
  const InvoicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final invoices = ref.watch(myInvoicesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.invoicesTitle)),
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
                    l10n.invoicesIntro,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  if (value.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Text(
                        l10n.invoicesEmpty,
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
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final paid = invoice.status == InvoiceStatus.paid;
    final hosted = invoice.hostedUrl;
    final pdf = invoice.pdfUrl;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.receipt_long_outlined),
      title: Text(l10n.invoicesInvoiceNumber(invoice.number)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${_date(invoice.issuedAt)} · '
            '${formatCents(invoice.totalCents)}',
          ),
          Text(
            invoiceStatusLabel(invoice.status, l10n),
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
              tooltip: l10n.invoicesDownloadPdf,
              icon: const Icon(Icons.download_outlined),
              onPressed: () => _open(context, ref, pdf),
            ),
    );
  }
}
