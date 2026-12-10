import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/error_messages.dart';
import '../../../core/money/money.dart';
import '../../../core/widgets/async_content.dart';
import '../../documents/presentation/documents_providers.dart';
import '../../invoices/domain/invoice.dart';
import '../domain/admin.dart';
import 'admin_common.dart';
import 'admin_providers.dart';

String _state(AdminInvoice invoice) => invoice.emailedAt == null
    ? invoice.status.label
    : '${invoice.status.label} · enviada por correo';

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
                hint: 'Buscar por número, nombre o correo',
                onSearch: (q) => setState(() => _query = q),
                filters: const [],
              ),
              const SizedBox(height: 8),
              Text(
                '${invoices.length} facturas · cobrado ${formatCents(collected)}. '
                'Las facturas emitidas no se pueden borrar.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              if (shown.isEmpty)
                const EmptyListMessage('No hay facturas.')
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
            _state(invoice),
            tone: paid ? StatusTone.good : StatusTone.danger,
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
