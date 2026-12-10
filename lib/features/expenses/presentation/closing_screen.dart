import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/money/money.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/glow.dart';
import '../../../l10n/l10n.dart';
import '../../flats/domain/flat.dart';
import '../../flats/presentation/flats_providers.dart';
import '../../profile/presentation/member_avatar.dart';
import '../../subscription/presentation/extras_gate.dart';
import '../domain/balance.dart';
import '../domain/settlement.dart';
import 'closing_report.dart';
import 'expense_labels.dart';
import 'expenses_providers.dart';

/// The closing of a period: the final total, balances and the transfers
/// that settle them. Only for archived flats, which are read-only, so the
/// summary computed here cannot change. It is an extra: it needs the trial
/// or the premium subscription.
class ClosingScreen extends ConsumerWidget {
  const ClosingScreen({super.key, required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flat = ref.watch(flatProvider(flatId));
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.expensesClosingTitle)),
      body: AsyncContent(
        value: flat,
        onRetry: () => ref.invalidate(flatProvider(flatId)),
        builder: (myFlat) => myFlat.flat.isArchived
            ? ExtrasGate(child: _Closing(flat: myFlat.flat))
            : EmptyState(
                icon: Icons.lock_clock_outlined,
                message: context.l10n.expensesClosingUnavailable,
              ),
      ),
    );
  }
}

class _Closing extends ConsumerWidget {
  const _Closing({required this.flat});

  final Flat flat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(balanceProvider(flat.id));
    final expenseCount = ref.watch(expensesProvider(flat.id)).value?.length;
    final members = ref.watch(flatMembersProvider(flat.id)).value ?? const [];
    final names = {
      for (final member in members) member.userId: member.displayName,
    };
    final avatars = {
      for (final member in members) member.userId: member.avatarPath,
    };
    final memberColors = GlowColors.of(context).memberColorsFor(members);
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;

    return AsyncContent(
      value: balance,
      onRetry: () => refreshExpenses(ref, flat.id),
      builder: (summary) {
        final transfers = proposeSettlement(summary);
        final sum = summary.members.fold<int>(0, (s, m) => s + m.balanceCents);
        String name(String id) => names[id] ?? '…';

        return ListView(
          padding: centeredPadding(context, top: 20, bottom: 40),
          children: [
            Text(flat.title, style: textTheme.headlineSmall),
            Text(
              formatDateRange(flat.startDate, flat.endDate),
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            if (flat.archivedAt case final archivedAt?)
              Text(
                l10n.expensesClosedOn(formatDate(archivedAt)),
                style: textTheme.labelLarge?.copyWith(color: colors.primary),
              ),
            const SizedBox(height: 20),
            Center(
              child: Text(
                l10n.expensesTotalSpent,
                style: textTheme.titleMedium,
              ),
            ),
            Center(
              child: Text(
                formatCents(summary.totalCents),
                style: textTheme.displayMedium,
              ),
            ),
            if (expenseCount != null)
              Center(
                child: Text(
                  l10n.expensesRecordedCount(expenseCount),
                  style: textTheme.bodyMedium,
                ),
              ),
            const SizedBox(height: 16),
            Center(
              child: _SharePdfButton(
                report: () => ClosingReport.from(
                  flat: flat,
                  summary: summary,
                  names: names,
                  expenseCount: expenseCount ?? 0,
                  l10n: l10n,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(l10n.expensesFinalBalances, style: textTheme.titleLarge),
            const SizedBox(height: 8),
            for (final member in summary.members)
              Card(
                child: ListTile(
                  leading: MemberAvatar(
                    color: memberColors[member.memberId] ?? colors.primary,
                    name: name(member.memberId),
                    avatarPath: avatars[member.memberId],
                    size: 36,
                  ),
                  title: Text(
                    name(member.memberId),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  // The balance goes under the name, not beside it, so a
                  // long amount never squeezes the name on a narrow phone.
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        balanceLabel(member, l10n),
                        style: textTheme.labelLarge?.copyWith(
                          color: balanceColor(member.status, context),
                        ),
                      ),
                      Text(
                        l10n.expensesPaidAndShare(
                          formatCents(member.paidCents),
                          formatCents(member.assignedCents),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 24),
            Text(l10n.expensesToSettleUp, style: textTheme.titleLarge),
            const SizedBox(height: 8),
            if (transfers.isEmpty)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.check_circle_outline),
                  title: Text(l10n.expensesNobodyOwes),
                ),
              )
            else
              for (final transfer in transfers)
                Card(
                  child: ListTile(
                    leading: Icon(
                      balanceIcon(BalanceStatus.mustPay),
                      color: balanceColor(BalanceStatus.mustPay, context),
                    ),
                    title: Text(
                      l10n.expensesTransfer(
                        name(transfer.fromId),
                        formatCents(transfer.amountCents),
                        name(transfer.toId),
                      ),
                    ),
                  ),
                ),
            const SizedBox(height: 16),
            Text(
              l10n.expensesBalancesCheck(formatCents(sum)),
              style: textTheme.bodySmall,
            ),
          ],
        );
      },
    );
  }
}

/// Builds the closing's PDF and hands it to the share sheet. The report is
/// built on tap, so it always matches what the screen shows.
class _SharePdfButton extends ConsumerStatefulWidget {
  const _SharePdfButton({required this.report});

  final ClosingReport Function() report;

  @override
  ConsumerState<_SharePdfButton> createState() => _SharePdfButtonState();
}

class _SharePdfButtonState extends ConsumerState<_SharePdfButton> {
  bool _sharing = false;

  Future<void> _share() async {
    setState(() => _sharing = true);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final sharer = ref.read(closingPdfSharerProvider);
    try {
      final report = widget.report();
      await sharer.share(await buildClosingPdf(report, l10n), report.fileName);
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.expensesSharePdfFailed)),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) => FilledButton.tonalIcon(
    onPressed: _sharing ? null : _share,
    icon: _sharing
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.picture_as_pdf_outlined),
    label: Text(context.l10n.expensesSharePdf),
  );
}
