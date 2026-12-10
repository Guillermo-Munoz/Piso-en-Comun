import '../../../l10n/l10n.dart';
import '../domain/invoice.dart';

/// The invoice's state in words, in the app's language.
String invoiceStatusLabel(InvoiceStatus status, [AppLocalizations? l10n]) {
  final t = l10n ?? currentL10n;
  return switch (status) {
    InvoiceStatus.open => t.invoicesStatusOpen,
    InvoiceStatus.paid => t.invoicesStatusPaid,
    InvoiceStatus.voided => t.invoicesStatusVoid,
    InvoiceStatus.uncollectible => t.invoicesStatusUncollectible,
  };
}
