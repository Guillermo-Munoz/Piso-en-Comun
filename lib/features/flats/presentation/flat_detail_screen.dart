import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/errors/error_view.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/money/money.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/fridge.dart';
import '../../agenda/domain/activity.dart';
import '../../agenda/presentation/agenda_labels.dart';
import '../../agenda/presentation/agenda_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../documents/presentation/documents_providers.dart';
import '../../expenses/domain/balance.dart';
import '../../expenses/presentation/expenses_providers.dart';
import '../../expenses/presentation/expenses_screen.dart';
import '../domain/flat.dart';
import 'flat_labels.dart';
import 'flats_providers.dart';

class FlatDetailScreen extends ConsumerWidget {
  const FlatDetailScreen({super.key, required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flat = ref.watch(flatProvider(flatId));
    return switch (flat) {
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
  }
}

enum _FlatAction { edit, archive, reactivate }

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
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/flats/$flatId/expenses/new'),
              icon: const Icon(Icons.add),
              label: const Text('Nuevo gasto'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () {
          refreshExpenses(ref, flatId);
          ref.invalidate(activitiesProvider(flatId));
          ref.invalidate(documentsProvider(flatId));
          return ref.refresh(flatProvider(flatId).future);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 112),
          children: [
            if (widget.refreshError case final error?)
              StaleDataBanner(error: error, onRetry: widget.onRetry),
            if (_flat.isArchived)
              Card(
                color: Theme.of(context).colorScheme.secondaryContainer,
                child: const ListTile(
                  leading: Icon(Icons.inventory_2_outlined),
                  title: Text('Piso archivado'),
                  subtitle: Text('Solo se puede consultar.'),
                ),
              ),
            Entrance(child: _FlatHeader(myFlat: widget.myFlat)),
            const SizedBox(height: 20),
            Entrance(index: 1, child: _MemberMagnets(flatId: flatId)),
            const SizedBox(height: 28),
            Entrance(index: 2, child: _BalanceTicket(flatId: flatId)),
            const SizedBox(height: 28),
            Entrance(index: 3, child: _NextActivityNote(flatId: flatId)),
            const SizedBox(height: 28),
            Entrance(index: 4, child: _Sections(flatId: flatId)),
          ],
        ),
      ),
    );
  }
}

class _FlatHeader extends StatelessWidget {
  const _FlatHeader({required this.myFlat});

  final MyFlat myFlat;

  @override
  Widget build(BuildContext context) {
    final flat = myFlat.flat;
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(flat.title, style: textTheme.displaySmall),
        const SizedBox(height: 8),
        Text(
          flat.address,
          style: textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
        ),
        Text(
          formatDateRange(flat.startDate, flat.endDate),
          style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
        if (flat.description case final description?
            when description.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(description),
        ],
        const SizedBox(height: 12),
        Chip(
          avatar: const Icon(Icons.badge_outlined, size: 18),
          label: Text('Tu rol: ${roleLabel(myFlat.role)}'),
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

/// One magnet per flatmate; tapping the row opens the members screen.
class _MemberMagnets extends ConsumerWidget {
  const _MemberMagnets({required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(flatMembersProvider(flatId)).value;
    if (members == null || members.isEmpty) return const SizedBox.shrink();
    final magnets = FridgeColors.of(context).magnetsFor(members);
    final userId = ref.watch(currentUserProvider)?.id;
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: 'Miembros: ${members.length}',
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/flats/$flatId/members'),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: ExcludeSemantics(
            child: Wrap(
              spacing: 14,
              runSpacing: 12,
              children: [
                for (final member in members)
                  SizedBox(
                    width: 60,
                    child: Column(
                      children: [
                        Magnet(
                          color: magnets[member.userId]!,
                          name: member.displayName,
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
            ),
          ),
        ),
      ),
    );
  }
}

/// The current user's balance as a till ticket held by their magnet.
class _BalanceTicket extends ConsumerWidget {
  const _BalanceTicket({required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(balanceProvider(flatId)).value;
    final members = ref.watch(flatMembersProvider(flatId)).value ?? const [];
    final userId = ref.watch(currentUserProvider)?.id;
    final mine = summary == null || userId == null
        ? null
        : balanceOf(summary, userId);
    if (mine == null) return const SizedBox.shrink();

    final fridge = FridgeColors.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final me = members.where((m) => m.userId == userId).firstOrNull;
    final magnet = fridge.magnetsFor(members)[userId] ?? colors.primary;

    final (headline, amountColor) = switch (mine.status) {
      BalanceStatus.mustPay => ('Debes', fridge.debit),
      BalanceStatus.mustReceive => ('Te deben', fridge.credit),
      BalanceStatus.settled => ('Estás al día', colors.onSurface),
    };

    return ReStick(
      trigger: mine.balanceCents,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Material(
              color: colors.surfaceContainerLowest,
              elevation: 2,
              shadowColor: colors.shadow.withValues(alpha: 0.25),
              shape: const _TicketBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => context.push('/flats/$flatId/expenses'),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 30, 24, 30),
                  child: Column(
                    children: [
                      Text(headline, style: textTheme.titleLarge),
                      if (mine.status != BalanceStatus.settled)
                        AnimatedMoney(
                          cents: mine.balanceCents.abs(),
                          style: textTheme.displayMedium?.copyWith(
                            color: amountColor,
                          ),
                        ),
                      const SizedBox(height: 10),
                      Text(
                        'Has pagado ${formatCents(mine.paidCents)} · '
                        'Te corresponde ${formatCents(mine.assignedCents)}',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Total del piso: ${formatCents(summary!.totalCents)}',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Magnet(color: magnet, name: me?.displayName ?? 'Tú', size: 30),
        ],
      ),
    );
  }
}

/// A till ticket: straight top, torn zigzag bottom.
class _TicketBorder extends ShapeBorder {
  const _TicketBorder();

  static const _tooth = 9.0;
  static const _radius = 14.0;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final path = Path()
      ..moveTo(rect.left, rect.top + _radius)
      ..quadraticBezierTo(rect.left, rect.top, rect.left + _radius, rect.top)
      ..lineTo(rect.right - _radius, rect.top)
      ..quadraticBezierTo(rect.right, rect.top, rect.right, rect.top + _radius)
      ..lineTo(rect.right, rect.bottom - _tooth);
    final teeth = (rect.width / (_tooth * 2)).floor();
    final step = rect.width / teeth;
    for (var i = teeth - 1; i >= 0; i--) {
      final x = rect.left + i * step;
      path
        ..lineTo(x + step / 2, rect.bottom)
        ..lineTo(x, rect.bottom - _tooth);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}

/// The next thing on the agenda, as a note stuck to the door.
class _NextActivityNote extends ConsumerWidget {
  const _NextActivityNote({required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activities = ref.watch(activitiesProvider(flatId)).value;
    if (activities == null) return const SizedBox.shrink();
    final now = DateTime.now();
    final next = upcomingActivities(activities, now).firstOrNull;
    final fridge = FridgeColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    void open() => context.push('/flats/$flatId/agenda');

    if (next == null) {
      return PostItNote(
        color: fridge.postIt(ActivityCategory.shopping),
        tilt: 1.2,
        onTap: open,
        child: Row(
          children: [
            const Icon(Icons.event_available_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Nada pendiente en la agenda.',
                style: textTheme.titleMedium?.copyWith(color: fridgeInk),
              ),
            ),
          ],
        ),
      );
    }

    return ReStick(
      trigger: (next.id, next.date, next.startTime, next.title),
      child: PostItNote(
        color: fridge.postIt(next.category),
        tilt: -1.8,
        onTap: open,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              next.title,
              style: textTheme.headlineSmall?.copyWith(color: fridgeInk),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(categoryIcon(next.category), size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${relativeDayLabel(next.date, now)}, '
                    '${timeRangeLabel(next)}',
                    style: textTheme.titleSmall?.copyWith(color: fridgeInk),
                  ),
                ),
              ],
            ),
            if (next.area case final area? when area.isNotEmpty)
              Text(
                area,
                style: textTheme.bodyMedium?.copyWith(color: fridgeInk),
              ),
          ],
        ),
      ),
    );
  }
}

/// The flat's sections, each with a live summary of what is inside.
class _Sections extends ConsumerWidget {
  const _Sections({required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activities = ref.watch(activitiesProvider(flatId)).value;
    final expenses = ref.watch(expensesProvider(flatId)).value;
    final documents = ref.watch(documentsProvider(flatId)).value;
    final members = ref.watch(flatMembersProvider(flatId)).value;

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
          _SectionTile(
            icon: Icons.event_note_outlined,
            title: 'Agenda',
            summary: count(upcoming, 'pendiente', 'pendientes'),
            onTap: () => context.push('/flats/$flatId/agenda'),
          ),
          const Divider(height: 1, indent: 72),
          _SectionTile(
            icon: Icons.receipt_long_outlined,
            title: 'Gastos',
            summary: total == null ? null : formatCents(total),
            onTap: () => context.push('/flats/$flatId/expenses'),
          ),
          const Divider(height: 1, indent: 72),
          _SectionTile(
            icon: Icons.folder_outlined,
            title: 'Documentos',
            summary: count(documents?.length, 'archivo', 'archivos'),
            onTap: () => context.push('/flats/$flatId/documents'),
          ),
          const Divider(height: 1, indent: 72),
          _SectionTile(
            icon: Icons.group_outlined,
            title: 'Miembros',
            summary: count(members?.length, 'persona', 'personas'),
            onTap: () => context.push('/flats/$flatId/members'),
          ),
        ],
      ),
    );
  }
}

class _SectionTile extends StatelessWidget {
  const _SectionTile({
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
    return ListTile(
      minTileHeight: 64,
      shape: const RoundedRectangleBorder(),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: colors.onPrimaryContainer, size: 22),
      ),
      title: Text(title, style: Theme.of(context).textTheme.titleMedium),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (summary != null)
            Text(
              summary!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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
