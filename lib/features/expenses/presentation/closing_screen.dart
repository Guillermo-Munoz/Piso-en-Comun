import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/money/money.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/glow.dart';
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
      appBar: AppBar(title: const Text('Cierre del periodo')),
      body: AsyncContent(
        value: flat,
        onRetry: () => ref.invalidate(flatProvider(flatId)),
        builder: (myFlat) => myFlat.flat.isArchived
            ? ExtrasGate(child: _Closing(flat: myFlat.flat))
            : const EmptyState(
                icon: Icons.lock_clock_outlined,
                message:
                    'El cierre estará disponible cuando se archive el piso.',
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
                'Cerrado el ${formatDate(archivedAt)}',
                style: textTheme.labelLarge?.copyWith(color: colors.primary),
              ),
            const SizedBox(height: 20),
            Center(child: Text('Total gastado', style: textTheme.titleMedium)),
            Center(
              child: Text(
                formatCents(summary.totalCents),
                style: textTheme.displayMedium,
              ),
            ),
            if (expenseCount != null)
              Center(
                child: Text(
                  '$expenseCount '
                  '${expenseCount == 1 ? 'gasto registrado' : 'gastos registrados'}',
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
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('Saldos finales', style: textTheme.titleLarge),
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
                        balanceLabel(member),
                        style: textTheme.labelLarge?.copyWith(
                          color: balanceColor(member.status, context),
                        ),
                      ),
                      Text(
                        'Ha pagado ${formatCents(member.paidCents)} · '
                        'Le corresponde ${formatCents(member.assignedCents)}',
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 24),
            Text('Para quedar en paz', style: textTheme.titleLarge),
            const SizedBox(height: 8),
            if (transfers.isEmpty)
              const Card(
                child: ListTile(
                  leading: Icon(Icons.check_circle_outline),
                  title: Text('Nadie debe nada: el piso está en paz.'),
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
                      '${name(transfer.fromId)} paga '
                      '${formatCents(transfer.amountCents)} a '
                      '${name(transfer.toId)}',
                    ),
                  ),
                ),
            const SizedBox(height: 16),
            Text(
              'Los saldos suman ${formatCents(sum)}: '
              'el balance cuadra al céntimo.',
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
    final sharer = ref.read(closingPdfSharerProvider);
    try {
      final report = widget.report();
      await sharer.share(await buildClosingPdf(report), report.fileName);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'No se ha podido compartir el PDF. Vuelve a intentarlo.',
          ),
        ),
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
    label: const Text('Compartir en PDF'),
  );
}
