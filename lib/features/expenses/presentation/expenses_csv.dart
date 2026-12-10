import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../l10n/l10n.dart';
import '../domain/balance.dart';
import '../domain/expense.dart';
import 'closing_report.dart';
import 'expense_labels.dart';

/// The flat's expenses as CSV, for a spreadsheet: one row per expense with
/// its participants, then the balance of every member and the total.
///
/// Spanish uses `;` between fields and a decimal comma, the way a
/// spreadsheet set to Spanish reads it; English uses `,` and a point.
/// Amounts are plain numbers in euros so they can be added up, and dates
/// are `yyyy-MM-dd` so they sort. Lines end in CRLF, as RFC 4180 asks.
String buildExpensesCsv({
  required List<Expense> expenses,
  required Map<String, String> namesById,
  required BalanceSummary summary,
  AppLocalizations? l10n,
}) {
  final texts = l10n ?? currentL10n;
  final separator = isEnglishChosen ? ',' : ';';
  String name(String id) => namesById[id] ?? '…';
  String row(List<String> fields) =>
      fields.map((field) => _quoted(field, separator)).join(separator);

  final lines = <String>[
    texts.expensesTitle,
    row([
      texts.expensesCsvDate,
      texts.expensesCsvConcept,
      texts.expensesCsvCategory,
      texts.expensesCsvAmount,
      texts.expensesCsvPaidBy,
      texts.expensesCsvSplit,
      texts.expensesCsvParticipants,
    ]),
    for (final expense in expenses)
      row([
        _isoDate(expense.date),
        expense.title,
        expenseCategoryLabel(expense.category, texts),
        _amount(expense.amountCents),
        name(expense.paidBy),
        switch (expense.splitMode) {
          SplitMode.equal => texts.expensesSplitEqual,
          SplitMode.custom => texts.expensesSplitCustom,
        },
        [
          for (final share in expense.shares)
            '${name(share.memberId)}: ${_amount(share.amountCents)}',
        ].join(' | '),
      ]),
    '',
    texts.expensesCsvBalancesTitle,
    row([
      texts.expensesCsvMember,
      texts.expensesCsvPaid,
      texts.expensesCsvShare,
      texts.expensesCsvBalance,
      texts.expensesCsvStatus,
    ]),
    for (final member in summary.members)
      row([
        name(member.memberId),
        _amount(member.paidCents),
        _amount(member.assignedCents),
        _amount(member.balanceCents),
        switch (member.status) {
          BalanceStatus.mustReceive => texts.expensesCsvMustReceive,
          BalanceStatus.mustPay => texts.expensesCsvMustPay,
          BalanceStatus.settled => texts.expensesBalanceSettled,
        },
      ]),
    row([
      texts.expensesCsvTotal,
      _amount(summary.totalCents),
      _amount(summary.totalCents),
      _amount(0),
      '',
    ]),
  ];
  return '${lines.join('\r\n')}\r\n';
}

/// "Piso Malasaña" → "gastos-piso-malasana.csv".
String expensesCsvFileName(String flatTitle, [AppLocalizations? l10n]) {
  final prefix = (l10n ?? currentL10n).expensesCsvFilePrefix;
  final plain = fileNameSlug(flatTitle);
  return plain.isEmpty ? '$prefix.csv' : '$prefix-$plain.csv';
}

/// A plain number of euros with the language's decimal mark and an ASCII
/// minus, which spreadsheets read as a number.
String _amount(int cents) =>
    '${cents < 0 ? '-' : ''}${formatCentsForInput(cents.abs())}';

String _isoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Quotes a field only when it needs it: when it holds the separator, a
/// quote or a line break. Quotes inside are doubled.
String _quoted(String field, String separator) {
  final needsQuotes =
      field.contains(separator) ||
      field.contains('"') ||
      field.contains('\n') ||
      field.contains('\r');
  return needsQuotes ? '"${field.replaceAll('"', '""')}"' : field;
}

/// Saves the CSV where the user chooses: a save dialog on Android, iOS and
/// desktop, a download on the web. Returns false when the user cancels.
abstract interface class ExpensesCsvSaver {
  Future<bool> save(String csv, String fileName);
}

class FilePickerCsvSaver implements ExpensesCsvSaver {
  @override
  Future<bool> save(String csv, String fileName) async {
    // The byte order mark lets Excel open the accents correctly.
    final bytes = Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(csv)]);
    final saved = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: 'text/csv',
    );
    return saved != null;
  }
}

final expensesCsvSaverProvider = Provider<ExpensesCsvSaver>(
  (ref) => FilePickerCsvSaver(),
);
