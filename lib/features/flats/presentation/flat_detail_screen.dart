import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/errors/error_view.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/money/money.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/widgets/connection_recovery.dart';
import '../../../core/widgets/glow.dart';
import '../../agenda/domain/activity.dart';
import '../../agenda/presentation/agenda_labels.dart';
import '../../agenda/presentation/agenda_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../documents/presentation/documents_providers.dart';
import '../../expenses/domain/balance.dart';
import '../../expenses/presentation/expenses_providers.dart';
import '../../expenses/presentation/expenses_screen.dart';
import '../domain/flat.dart';
import '../../issues/presentation/issues_providers.dart';
import '../../profile/presentation/member_avatar.dart';
import 'flat_cover.dart';
import 'flat_labels.dart';
import 'flats_providers.dart';

class FlatDetailScreen extends ConsumerWidget {
  const FlatDetailScreen({super.key, required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flat = ref.watch(flatProvider(flatId));
    final screen = switch (flat) {
      AsyncValue(value: final MyFlat value) => _FlatDetail(
        myFlat: value,
        refreshError: staleError(flat),
        onRetry: () => ref.invalidate(flatProvider(flatId)),
      ),
      AsyncError(:final error) => Scaffold(
        appBar: AppBar(title: const Text('Piso')),
        body: ErrorView(
          error: error,
          onRetry: () => ref.invalidate(flatProvider(flatId)),
        ),
      ),
      _ => Scaffold(
        appBar: AppBar(title: const Text('Piso')),
        body: const Center(child: CircularProgressIndicator()),
      ),
    };
    return ConnectionRecovery(
      provider: flatProvider(flatId),
      onReload: () => ref.invalidate(flatProvider(flatId)),
      recoveredMessage: 'Conexión recuperada: piso actualizado.',
      child: screen,
    );
  }
}

enum _FlatAction { edit, archive, reactivate }

/// The flat's home on a laptop: a summary column and a sections column.
const _twoColumnWidth = 1120.0;

/// The right column on a laptop: the flat's data, members and sections.
/// The left one, with the photo, balance and notes, takes the rest.
const _infoColumnWidth = 420.0;

class _FlatDetail extends ConsumerStatefulWidget {
  const _FlatDetail({
    required this.myFlat,
    required this.refreshError,
    required this.onRetry,
  });

  final MyFlat myFlat;

  /// Set when the last reload failed and the data shown may be stale.
  final Object? refreshError;
  final VoidCallback onRetry;

  @override
  ConsumerState<_FlatDetail> createState() => _FlatDetailState();
}

class _FlatDetailState extends ConsumerState<_FlatDetail> {
  bool _busy = false;

  Flat get _flat => widget.myFlat.flat;

  Future<void> _setArchived(bool archived) async {
    if (_busy) return;
    if (archived && !await _confirmArchive()) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(flatsRepositoryProvider)
          .setArchived(flatId: _flat.id, archived: archived);
      if (!mounted) return;
      refreshFlat(ref, _flat.id);
      _showMessage(archived ? 'Piso archivado.' : 'Piso reactivado.');
    } catch (error) {
      if (mounted) _showMessage(userMessageFor(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirmArchive() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Archivar el piso?'),
        content: const Text(
          'Los miembros podrán seguir consultando la agenda, los recibos y el '
          'balance, pero nadie podrá hacer cambios hasta que lo reactives.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Archivar'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  void _showMessage(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final permissions = widget.myFlat.permissions;
    final flatId = _flat.id;

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (permissions.canArchive)
            PopupMenuButton<_FlatAction>(
              enabled: !_busy,
              onSelected: (action) => switch (action) {
                _FlatAction.edit => context.push('/flats/$flatId/edit'),
                _FlatAction.archive => _setArchived(true),
                _FlatAction.reactivate => _setArchived(false),
              },
              itemBuilder: (context) => [
                if (permissions.canEditFlat)
                  const PopupMenuItem(
                    value: _FlatAction.edit,
                    child: Text('Editar datos'),
                  ),
                if (_flat.isArchived)
                  const PopupMenuItem(
                    value: _FlatAction.reactivate,
                    child: Text('Reactivar piso'),
                  )
                else
                  const PopupMenuItem(
                    value: _FlatAction.archive,
                    child: Text('Archivar piso'),
                  ),
              ],
            ),
        ],
      ),
      floatingActionButton: permissions.canCreateContent
          ? GlowButton(
              onPressed: () => context.push('/flats/$flatId/expenses/new'),
              icon: Icons.add,
              label: 'Nuevo gasto',
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () {
          refreshExpenses(ref, flatId);
          ref.invalidate(activitiesProvider(flatId));
          ref.invalidate(documentsProvider(flatId));
          ref.invalidate(issuesProvider(flatId));
          return ref.refresh(flatProvider(flatId).future);
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            // A laptop window shows the summary and the sections side by
            // side; a phone (or a narrow window) keeps one column.
            final twoColumns =
                windowSizeFor(constraints.maxWidth) == WindowSize.expanded;
            final side = centeredInset(
              constraints.maxWidth,
              maxWidth: twoColumns ? _twoColumnWidth : readableContentWidth,
              minSide: 20,
            );
            final members = Entrance(
              index: 1,
              child: _MemberOrbs(flatId: flatId),
            );
            final balance = Entrance(
              index: 2,
              child: _BalanceHero(flatId: flatId),
            );
            final nextActivity = Entrance(
              index: 3,
              child: _NextActivity(flatId: flatId),
            );
            final sections = Entrance(
              index: 4,
              child: _Sections(flatId: flatId),
            );
            final hasPhoto = _flat.coverPath != null;
            return ListView(
              padding: EdgeInsets.fromLTRB(side, 0, side, 112),
              children: [
                if (widget.refreshError case final error?)
                  StaleDataBanner(error: error, onRetry: widget.onRetry),
                if (_flat.isArchived)
                  Card(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const ListTile(
                          leading: Icon(Icons.inventory_2_outlined),
                          title: Text('Piso archivado'),
                          subtitle: Text('Solo se puede consultar.'),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(56, 0, 8, 8),
                          child: TextButton.icon(
                            onPressed: () =>
                                context.push('/flats/$flatId/closing'),
                            icon: const Icon(Icons.fact_check_outlined),
                            label: const Text('Ver el cierre del periodo'),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (twoColumns)
                  // On a laptop the photo, balance and notes stand on the
                  // left; the flat's data, members and sections on the
                  // right, as three separate blocks.
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (hasPhoto) ...[
                                Entrance(
                                  child: _FlatHeader(
                                    myFlat: widget.myFlat,
                                    part: _HeaderPart.photo,
                                  ),
                                ),
                                const SizedBox(height: 22),
                              ],
                              balance,
                              const SizedBox(height: 22),
                              nextActivity,
                            ],
                          ),
                        ),
                        const SizedBox(width: 40),
                        SizedBox(
                          width: _infoColumnWidth,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Entrance(
                                child: _FlatHeader(
                                  myFlat: widget.myFlat,
                                  part: _HeaderPart.details,
                                ),
                              ),
                              const SizedBox(height: 28),
                              members,
                              const SizedBox(height: 28),
                              sections,
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  Entrance(child: _FlatHeader(myFlat: widget.myFlat)),
                  const SizedBox(height: 16),
                  members,
                  const SizedBox(height: 14),
                  balance,
                  const SizedBox(height: 22),
                  nextActivity,
                  const SizedBox(height: 22),
                  sections,
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Which part of the flat's header to show: a laptop splits the photo and
/// the data into separate columns; a phone shows both, stacked.
enum _HeaderPart { both, photo, details }

class _FlatHeader extends StatelessWidget {
  const _FlatHeader({required this.myFlat, this.part = _HeaderPart.both});

  final MyFlat myFlat;
  final _HeaderPart part;

  @override
  Widget build(BuildContext context) {
    final flat = myFlat.flat;
    if (part == _HeaderPart.details) return _details(context);
    if (flat.coverPath == null) {
      return part == _HeaderPart.photo
          ? const SizedBox.shrink()
          : _details(context);
    }
    final photo = FlatCoverImage(flat: flat, hero: true);
    if (part == _HeaderPart.photo) return photo;
    final details = _details(context);
    // The flat's photo, stuck on the door above its name.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        photo,
        const SizedBox(height: 16),
        details,
      ],
    );
  }

  Widget _details(BuildContext context) {
    final flat = myFlat.flat;
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(flat.title, style: textTheme.displaySmall),
        const SizedBox(height: 6),
        Text(
          flat.address,
          style: textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
        ),
        Wrap(
          spacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              formatDateRange(flat.startDate, flat.endDate),
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            Text(
              'Tu rol: ${roleLabel(myFlat.role)}',
              style: textTheme.labelLarge?.copyWith(color: colors.primary),
            ),
          ],
        ),
        if (flat.description case final description?
            when description.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(description),
        ],
      ],
    );
  }
}

/// One orb per flatmate; tapping the row opens the members screen.
class _MemberOrbs extends ConsumerWidget {
  const _MemberOrbs({required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(flatMembersProvider(flatId)).value;
    if (members == null || members.isEmpty) return const SizedBox.shrink();
    final memberColors = GlowColors.of(context).memberColorsFor(members);
    final userId = ref.watch(currentUserProvider)?.id;
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: 'Miembros: ${members.length}',
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/flats/$flatId/members'),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Same look as the section rows below, so the block reads
                // as something to open.
                Row(
                  children: [
                    Icon(Icons.group_outlined, color: colors.primary),
                    const SizedBox(width: 12),
                    Text('Miembros', style: textTheme.titleMedium),
                    const Spacer(),
                    Text(
                      'Ver todos',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
                  ],
                ),
                const SizedBox(height: 12),
                _orbs(members, memberColors, userId, textTheme),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _orbs(
    List<FlatMember> members,
    Map<String, Color> memberColors,
    String? userId,
    TextTheme textTheme,
  ) => Wrap(
    spacing: 14,
    runSpacing: 12,
    children: [
      for (final member in members)
        SizedBox(
          width: 60,
          child: Column(
            children: [
              MemberAvatar(
                color: memberColors[member.userId]!,
                name: member.displayName,
                avatarPath: member.avatarPath,
                size: 48,
              ),
              const SizedBox(height: 6),
              Text(
                member.userId == userId
                    ? 'Tú'
                    : member.displayName.trim().isEmpty
                    ? 'Sin nombre'
                    : member.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium,
              ),
            ],
          ),
        ),
    ],
  );
}

/// The current user's balance, the hero of the flat's home: a card in the
/// palette's gradient that bumps when the amount changes.
class _BalanceHero extends ConsumerWidget {
  const _BalanceHero({required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(balanceProvider(flatId)).value;
    final userId = ref.watch(currentUserProvider)?.id;
    final mine = summary == null || userId == null
        ? null
        : balanceOf(summary, userId);
    if (mine == null) return const SizedBox.shrink();

    final textTheme = Theme.of(context).textTheme;
    const soft = Color(0xD9FFFFFF);

    final (headline, icon) = switch (mine.status) {
      BalanceStatus.mustPay => ('Debes', Icons.north_east),
      BalanceStatus.mustReceive => ('Te deben', Icons.south_west),
      BalanceStatus.settled => ('Estás al día', Icons.check),
    };

    return Bump(
      trigger: mine.balanceCents,
      child: GradientCard(
        onTap: () => context.push('/flats/$flatId/expenses'),
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Tu balance',
                  style: textTheme.titleMedium?.copyWith(color: soft),
                ),
                const Spacer(),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          headline,
                          style: textTheme.labelLarge?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            AnimatedMoney(
              cents: mine.balanceCents.abs(),
              style: textTheme.displayMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Has pagado ${formatCents(mine.paidCents)} · '
              'Te corresponde ${formatCents(mine.assignedCents)}',
              style: textTheme.bodyMedium?.copyWith(color: soft),
            ),
            const SizedBox(height: 2),
            Text(
              'Total del piso: ${formatCents(summary!.totalCents)}',
              style: textTheme.bodySmall?.copyWith(color: soft),
            ),
          ],
        ),
      ),
    );
  }
}

/// The next thing on the agenda, washed in its category's colour.
class _NextActivity extends ConsumerWidget {
  const _NextActivity({required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activities = ref.watch(activitiesProvider(flatId)).value;
    if (activities == null) return const SizedBox.shrink();
    final now = DateTime.now();
    final next = upcomingActivities(activities, now).firstOrNull;
    final glow = GlowColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    void open() => context.push('/flats/$flatId/agenda');

    if (next == null) {
      return GlowTile(
        color: Theme.of(context).colorScheme.primary,
        onTap: open,
        child: Row(
          children: [
            const Icon(Icons.event_available_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Nada pendiente en la agenda.',
                style: textTheme.titleMedium,
              ),
            ),
          ],
        ),
      );
    }

    return Bump(
      trigger: (next.id, next.date, next.startTime, next.title),
      child: GlowTile(
        color: glow.categoryTint(next.category),
        onTap: open,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(next.title, style: textTheme.headlineSmall),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(categoryIcon(next.category), size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${relativeDayLabel(next.date, now)}, '
                    '${timeRangeLabel(next)}',
                    style: textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            if (next.area case final area? when area.isNotEmpty)
              Text(area, style: textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

/// The flat's sections as one list, each row with a live summary of what
/// is inside. Members live in the orb row above.
class _Sections extends ConsumerWidget {
  const _Sections({required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activities = ref.watch(activitiesProvider(flatId)).value;
    final expenses = ref.watch(expensesProvider(flatId)).value;
    final documents = ref.watch(documentsProvider(flatId)).value;
    final pendingIssues = ref.watch(pendingIssuesCountProvider(flatId));

    final upcoming = activities == null
        ? null
        : upcomingActivities(activities, DateTime.now()).length;
    final total = expenses?.fold<int>(0, (sum, e) => sum + e.amountCents);

    String? count(int? n, String one, String many) =>
        n == null ? null : '$n ${n == 1 ? one : many}';

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _SectionRow(
            icon: Icons.event_note_outlined,
            title: 'Agenda',
            summary: count(upcoming, 'pendiente', 'pendientes'),
            onTap: () => context.push('/flats/$flatId/agenda'),
          ),
          const Divider(height: 1, indent: 56),
          _SectionRow(
            icon: Icons.receipt_long_outlined,
            title: 'Gastos',
            summary: total == null ? null : formatCents(total),
            onTap: () => context.push('/flats/$flatId/expenses'),
          ),
          const Divider(height: 1, indent: 56),
          _SectionRow(
            icon: Icons.folder_outlined,
            title: 'Documentos',
            summary: count(documents?.length, 'archivo', 'archivos'),
            onTap: () => context.push('/flats/$flatId/documents'),
          ),
          const Divider(height: 1, indent: 56),
          _SectionRow(
            icon: Icons.build_outlined,
            title: 'Averías',
            summary: count(pendingIssues, 'pendiente', 'pendientes'),
            onTap: () => context.push('/flats/$flatId/issues'),
          ),
        ],
      ),
    );
  }
}

class _SectionRow extends StatelessWidget {
  const _SectionRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.summary,
  });

  final IconData icon;
  final String title;
  final String? summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return ListTile(
      minTileHeight: 52,
      shape: const RoundedRectangleBorder(),
      leading: Icon(icon, color: colors.primary),
      title: Text(title, style: textTheme.titleMedium),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (summary != null)
            Text(
              summary!,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
        ],
      ),
      onTap: onTap,
    );
  }
}
