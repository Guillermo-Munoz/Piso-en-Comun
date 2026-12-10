import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/error_messages.dart';
import '../../../core/money/money.dart';
import '../../../core/widgets/async_content.dart';
import '../../../l10n/l10n.dart';
import '../../documents/presentation/documents_providers.dart';
import '../../invoices/domain/invoice.dart';
import '../../invoices/presentation/invoice_labels.dart';
import '../domain/admin.dart';
import 'admin_common.dart';
import 'admin_providers.dart';

String _state(AdminInvoice invoice, AppLocalizations l10n) {
  final status = invoiceStatusLabel(invoice.status, l10n);
  return invoice.emailedAt == null ? status : l10n.adminInvoiceEmailed(status);
}

/// Every subscription invoice. There is no delete: Spanish rules keep
/// issued invoices, and the database refuses it anyway.
class AdminInvoicesView extends ConsumerStatefulWidget {
  const AdminInvoicesView({super.key});

  @override
  ConsumerState<AdminInvoicesView> createState() => _AdminInvoicesViewState();
}

class _AdminInvoicesViewState extends ConsumerState<AdminInvoicesView> {
  String _query = '';

  bool _matches(AdminInvoice invoice) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return invoice.number.toLowerCase().contains(q) ||
        invoice.userName.toLowerCase().contains(q) ||
        (invoice.userEmail?.toLowerCase().contains(q) ?? false);
  }

  @override
  Widget build(BuildContext context) {
    return AsyncContent(
      value: ref.watch(adminInvoicesProvider),
      onRetry: () => ref.invalidate(adminInvoicesProvider),
      builder: (invoices) {
        final l10n = context.l10n;
        final shown = invoices.where(_matches).toList();
        final collected = invoices
            .where((i) => i.status == InvoiceStatus.paid)
            .fold<int>(0, (sum, i) => sum + i.totalCents);
        return RefreshIndicator(
          onRefresh: () => ref.refresh(adminInvoicesProvider.future),
          child: ListView(
            padding: adminPadding(context),
            children: [
              ListToolbar(
                hint: l10n.adminInvoicesSearch,
                onSearch: (q) => setState(() => _query = q),
                filters: const [],
              ),
              const SizedBox(height: 8),
              Text(
                l10n.adminInvoicesSummary(
                  invoices.length,
                  formatCents(collected),
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              if (shown.isEmpty)
                EmptyListMessage(l10n.adminNoInvoices)
              else
                for (final invoice in shown) _InvoiceTile(invoice),
            ],
          ),
        );
      },
    );
  }
}

class _InvoiceTile extends ConsumerWidget {
  const _InvoiceTile(this.invoice);

  final AdminInvoice invoice;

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
    final paid = invoice.status == InvoiceStatus.paid;
    final pdf = invoice.pdfUrl;
    final hosted = invoice.hostedUrl;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.receipt_long_outlined),
      title: Text('${invoice.number} · ${invoice.userName}'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Text(
            '${adminDateFormat.format(invoice.issuedAt)} · '
            '${formatCents(invoice.totalCents)}'
            '${invoice.userEmail == null ? '' : ' · ${invoice.userEmail}'}',
          ),
          StatusLabel(
            _state(invoice, l10n),
            tone: paid ? StatusTone.good : StatusTone.danger,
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
