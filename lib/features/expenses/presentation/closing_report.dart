import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../core/formatting/dates.dart';
import '../../../core/money/money.dart';
import '../../../l10n/l10n.dart';
import '../../flats/domain/flat.dart';
import '../domain/balance.dart';
import '../domain/settlement.dart';
import 'expense_labels.dart';

/// One member's line of the closing.
class ClosingBalanceRow {
  const ClosingBalanceRow({
    required this.name,
    required this.paid,
    required this.assigned,
    required this.balance,
  });

  final String name;
  final String paid;
  final String assigned;
  final String balance;
}

/// The closing of a period as text, the same words as the closing screen,
/// ready to be laid out in a PDF.
class ClosingReport {
  const ClosingReport({
    required this.title,
    required this.period,
    required this.closedOn,
    required this.total,
    required this.expenseCount,
    required this.balances,
    required this.transfers,
    required this.check,
    required this.fileName,
  });

  factory ClosingReport.from({
    required Flat flat,
    required BalanceSummary summary,
    required Map<String, String> names,
    required int expenseCount,
    AppLocalizations? l10n,
  }) {
    final texts = l10n ?? currentL10n;
    String name(String id) => names[id] ?? texts.expensesFormerMember;
    final transfers = proposeSettlement(summary);
    final sum = summary.members.fold<int>(0, (s, m) => s + m.balanceCents);
    return ClosingReport(
      title: flat.title,
      period: formatDateRange(flat.startDate, flat.endDate),
      closedOn: switch (flat.archivedAt) {
        final archivedAt? => texts.expensesClosedOn(formatDate(archivedAt)),
        null => null,
      },
      total: formatCents(summary.totalCents),
      expenseCount: texts.expensesRecordedCount(expenseCount),
      balances: [
        for (final member in summary.members)
          ClosingBalanceRow(
            name: name(member.memberId),
            paid: formatCents(member.paidCents),
            assigned: formatCents(member.assignedCents),
            balance: balanceLabel(member, texts),
          ),
      ],
      transfers: transfers.isEmpty
          ? [texts.expensesNobodyOwes]
          : [
              for (final t in transfers)
                texts.expensesTransfer(
                  name(t.fromId),
                  formatCents(t.amountCents),
                  name(t.toId),
                ),
            ],
      check: texts.expensesBalancesCheck(formatCents(sum)),
      fileName: closingFileName(flat.title, texts),
    );
  }

  final String title;
  final String period;
  final String? closedOn;
  final String total;
  final String expenseCount;
  final List<ClosingBalanceRow> balances;
  final List<String> transfers;
  final String check;
  final String fileName;
}

const _plainLetters = {
  'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a', //
  'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e', //
  'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i', //
  'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o', //
  'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u', //
  'ñ': 'n', 'ç': 'c',
};

/// "Piso Lavapiés" → "piso-lavapies": only letters, digits and dashes, so
/// every app and file system accepts it in a file name.
String fileNameSlug(String text) => text
    .toLowerCase()
    .split('')
    .map((c) => _plainLetters[c] ?? c)
    .join()
    .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');

/// "Piso Lavapiés" → "cierre-piso-lavapies.pdf".
String closingFileName(String flatTitle, [AppLocalizations? l10n]) {
  final prefix = (l10n ?? currentL10n).expensesClosingFilePrefix;
  final plain = fileNameSlug(flatTitle);
  return plain.isEmpty ? '$prefix.pdf' : '$prefix-$plain.pdf';
}

/// Lays out [report] as an A4 PDF with the app's typeface, which has every
/// character the amounts use (€, the minus sign, the non-breaking space).
Future<Uint8List> buildClosingPdf(
  ClosingReport report, [
  AppLocalizations? l10n,
]) async {
  final texts = l10n ?? currentL10n;
  final regular = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Outfit-400.ttf'),
  );
  final bold = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Outfit-600.ttf'),
  );
  const ink = PdfColor.fromInt(0xFF1B2333);
  const muted = PdfColor.fromInt(0xFF5B6477);
  const accent = PdfColor.fromInt(0xFF8B2BD9);
  const rule = PdfColor.fromInt(0xFFD9DEE8);

  final document = pw.Document(
    title: '${texts.expensesClosingTitle} · ${report.title}',
    creator: 'Piso en Común',
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );

  pw.Widget heading(String text) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 24, bottom: 8),
    child: pw.Text(
      text,
      style: pw.TextStyle(font: bold, fontSize: 15, color: ink),
    ),
  );

  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(48),
      footer: (context) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Piso en Común · ${texts.expensesClosingTitle}',
            style: const pw.TextStyle(fontSize: 9, color: muted),
          ),
          pw.Text(
            '${context.pageNumber}/${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: muted),
          ),
        ],
      ),
      build: (context) => [
        pw.Text(
          texts.expensesClosingTitle.toUpperCase(),
          style: pw.TextStyle(
            font: bold,
            fontSize: 10,
            letterSpacing: 1.5,
            color: accent,
          ),
        ),
        pw.SizedBox(height: 6),
        pw.Text(
          report.title,
          style: pw.TextStyle(font: bold, fontSize: 24, color: ink),
        ),
        pw.Text(report.period, style: const pw.TextStyle(color: muted)),
        if (report.closedOn case final closedOn?)
          pw.Text(closedOn, style: const pw.TextStyle(color: muted)),
        pw.SizedBox(height: 24),
        pw.Container(
          padding: const pw.EdgeInsets.all(16),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: rule),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    texts.expensesTotalSpent,
                    style: const pw.TextStyle(color: muted),
                  ),
                  pw.Text(
                    report.expenseCount,
                    style: const pw.TextStyle(fontSize: 10, color: muted),
                  ),
                ],
              ),
              pw.Text(
                report.total,
                style: pw.TextStyle(font: bold, fontSize: 22, color: ink),
              ),
            ],
          ),
        ),
        heading(texts.expensesFinalBalances),
        pw.TableHelper.fromTextArray(
          headers: [
            texts.expensesTablePerson,
            texts.expensesTablePaid,
            texts.expensesTableShare,
            texts.expensesTableBalance,
          ],
          data: [
            for (final row in report.balances)
              [row.name, row.paid, row.assigned, row.balance],
          ],
          border: null,
          headerStyle: pw.TextStyle(font: bold, fontSize: 10, color: muted),
          cellStyle: const pw.TextStyle(fontSize: 11, color: ink),
          headerDecoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: rule)),
          ),
          rowDecoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: rule, width: 0.5)),
          ),
          cellAlignments: {
            0: pw.Alignment.centerLeft,
            1: pw.Alignment.centerRight,
            2: pw.Alignment.centerRight,
            3: pw.Alignment.centerRight,
          },
          headerAlignments: {
            0: pw.Alignment.centerLeft,
            1: pw.Alignment.centerRight,
            2: pw.Alignment.centerRight,
            3: pw.Alignment.centerRight,
          },
          cellPadding: const pw.EdgeInsets.symmetric(
            vertical: 6,
            horizontal: 4,
          ),
        ),
        heading(texts.expensesToSettleUp),
        for (final transfer in report.transfers)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 6),
            child: pw.Row(
              children: [
                pw.Container(
                  width: 6,
                  height: 6,
                  decoration: const pw.BoxDecoration(
                    color: accent,
                    shape: pw.BoxShape.circle,
                  ),
                ),
                pw.SizedBox(width: 10),
                pw.Text(transfer, style: const pw.TextStyle(color: ink)),
              ],
            ),
          ),
        pw.SizedBox(height: 16),
        pw.Text(
          report.check,
          style: const pw.TextStyle(fontSize: 9, color: muted),
        ),
      ],
    ),
  );
  return document.save();
}

/// Hands a PDF to the system share sheet (WhatsApp, email, files…).
abstract interface class ClosingPdfSharer {
  Future<void> share(List<int> bytes, String fileName);
}

class PrintingPdfSharer implements ClosingPdfSharer {
  @override
  Future<void> share(List<int> bytes, String fileName) async {
    final shared = await Printing.sharePdf(
      bytes: Uint8List.fromList(bytes),
      filename: fileName,
    );
    if (!shared) throw StateError('The PDF could not be shared');
  }
}

final closingPdfSharerProvider = Provider<ClosingPdfSharer>(
  (ref) => PrintingPdfSharer(),
);
