import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/layout/adaptive_layout.dart';
import '../../../core/formatting/dates.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/glow.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../flats/domain/flat.dart';
import '../../flats/presentation/flats_providers.dart';
import '../../../l10n/l10n.dart';
import '../domain/activity.dart';
import 'agenda_labels.dart';
import 'agenda_providers.dart';

class AgendaScreen extends ConsumerStatefulWidget {
  const AgendaScreen({super.key, required this.flatId});

  final String flatId;

  @override
  ConsumerState<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends ConsumerState<AgendaScreen> {
  ActivityCategory? _category;
  DateTime? _day;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Back in the app: whatever changed meanwhile is read again.
    _lifecycle = AppLifecycleListener(onResume: _reload);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _reload() => ref.invalidate(activitiesProvider(widget.flatId));

  Future<void> _pickDay(Flat? flat, List<Activity> activities) async {
    final today = DateTime.now();
    var initial = _day ?? pickerStartDay(activities, today);
    final bounds = datePickerBounds(
      value: initial,
      firstDate: flat?.startDate,
      lastDate: flat?.endDate,
      now: today,
    );
    initial = bounds.initial;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: bounds.first,
      lastDate: bounds.last,
    );
    if (picked != null) setState(() => _day = picked);
  }

  String _emptyMessage(AppLocalizations l10n) {
    final category = _category == null
        ? null
        : categoryLabel(_category!, l10n).toLowerCase();
    final day = _day == null ? null : formatLongDate(_day!);
    return switch ((category, day)) {
      (null, null) => l10n.agendaEmpty,
      (final category?, null) => l10n.agendaEmptyCategory(category),
      (null, final day?) => l10n.agendaEmptyDay(day),
      (final category?, final day?) => l10n.agendaEmptyCategoryDay(
        category,
        day,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    ref.listen(agendaLiveUpdatesProvider(widget.flatId), (previous, next) {
      if (previous != null && next > previous) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.agendaRecovered)));
      }
    });
    final activities = ref.watch(activitiesProvider(widget.flatId));
    final myFlat = ref.watch(flatProvider(widget.flatId)).value;
    final permissions = myFlat?.permissions;
    final sorted = groupAgenda(activities.value ?? const [])
        .expand((d) => d.activities)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.agendaTitle),
        actions: [
          IconButton(
            tooltip: l10n.agendaPickDay,
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: () => _pickDay(myFlat?.flat, sorted),
          ),
        ],
      ),
      floatingActionButton: permissions?.canCreateContent ?? false
          ? GlowButton(
              onPressed: () =>
                  context.push('/flats/${widget.flatId}/agenda/new'),
              icon: Icons.add,
              label: l10n.agendaNewActivity,
            )
          : null,
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: centeredPadding(
              context,
              top: 8,
              bottom: 8,
              side: 12,
              maxWidth: _agendaMaxWidth,
            ),
            child: Row(
              children: [
                if (_day case final day?)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InputChip(
                      avatar: const Icon(Icons.event, size: 18),
                      label: Text(formatLongDate(day)),
                      onDeleted: () => setState(() => _day = null),
                      deleteButtonTooltipMessage: l10n.agendaShowAllDays,
                    ),
                  ),
                for (final category in ActivityCategory.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      avatar: Icon(categoryIcon(category), size: 18),
                      label: Text(categoryShortLabel(category, l10n)),
                      selected: _category == category,
                      onSelected: (selected) => setState(
                        () => _category = selected ? category : null,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: AsyncContent(
              value: activities,
              onRetry: _reload,
              builder: (list) {
                final days = groupAgenda(list, category: _category, day: _day);
                return RefreshIndicator(
                  onRefresh: () {
                    _reload();
                    return ref.read(activitiesProvider(widget.flatId).future);
                  },
                  child: days.isEmpty
                      ? EmptyState(
                          icon: Icons.event_busy_outlined,
                          message: _emptyMessage(l10n),
                        )
                      : LayoutBuilder(
                          builder: (context, constraints) => ListView(
                            padding: centeredPadding(
                              context,
                              bottom: 112,
                              maxWidth: _agendaMaxWidth,
                            ),
                            children: [
                              for (final day in days) ...[
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    4,
                                    20,
                                    4,
                                    14,
                                  ),
                                  child: Text(
                                    formatLongDate(day.date),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge,
                                  ),
                                ),
                                _NoteGrid(
                                  width:
                                      constraints.maxWidth -
                                      2 *
                                          centeredInset(
                                            constraints.maxWidth,
                                            maxWidth: _agendaMaxWidth,
                                          ),
                                  children: [
                                    for (final (i, activity)
                                        in day.activities.indexed)
                                      _ActivityNote(
                                        key: ValueKey(activity.id),
                                        activity: activity,
                                        permissions: permissions,
                                        tilt:
                                            _tilts[(i + day.date.day) %
                                                _tilts.length],
                                        index: i,
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Tilts a hand gives notes stuck one after another.
const _tilts = [-1.6, 1.2, -0.7, 1.7, -1.1];

/// Notes in as many columns as fit, each at least [minNoteWidth] wide: one
/// full-width note per row on a phone, two on a tablet, up to four.
/// Room for four notes side by side: the agenda uses a wide window for more
/// columns instead of wider notes.
const _agendaMaxWidth = 4 * _NoteGrid.minNoteWidth + 3 * _NoteGrid.gap;

class _NoteGrid extends StatelessWidget {
  const _NoteGrid({required this.width, required this.children});

  /// Wide enough for a long title and the time range on one or two lines.
  static const minNoteWidth = 280.0;
  static const gap = 14.0;

  final double width;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final columns = ((width + gap) / (minNoteWidth + gap)).floor().clamp(1, 4);
    final noteWidth = (width - gap * (columns - 1)) / columns;
    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: [
        for (final child in children) SizedBox(width: noteWidth, child: child),
      ],
    );
  }
}

class _ActivityNote extends ConsumerWidget {
  const _ActivityNote({
    super.key,
    required this.activity,
    required this.permissions,
    required this.tilt,
    required this.index,
  });

  final Activity activity;
  final FlatPermissions? permissions;
  final double tilt;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserProvider)?.id ?? '';
    final canEdit =
        permissions?.canEditItem(
          createdBy: activity.createdBy,
          userId: userId,
        ) ??
        false;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;

    return Entrance(
      index: index,
      // A change made by a flatmate lands visibly: the note re-sticks.
      child: Bump(
        trigger: (
          activity.date,
          activity.startTime,
          activity.endTime,
          activity.title,
          activity.area,
          activity.category,
        ),
        child: GlowTile(
          color: GlowColors.of(context).categoryTint(activity.category),
          onTap: () => showModalBottomSheet<void>(
            context: context,
            showDragHandle: true,
            builder: (context) =>
                _ActivityDetails(activity: activity, canEdit: canEdit),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    categoryIcon(activity.category),
                    size: 20,
                    semanticLabel: categoryLabel(activity.category, l10n),
                  ),
                  const Spacer(),
                  if (canEdit)
                    Icon(
                      Icons.edit_outlined,
                      size: 18,
                      semanticLabel: l10n.agendaCanEdit,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(timeRangeLabel(activity), style: textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                activity.title,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (activity.area case final area? when area.isNotEmpty)
                Text(area, style: textTheme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityDetails extends StatelessWidget {
  const _ActivityDetails({required this.activity, required this.canEdit});

  final Activity activity;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(activity.title, style: textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              '${formatLongDate(activity.date)}, ${timeRangeLabel(activity)}',
            ),
            Text(categoryLabel(activity.category, l10n)),
            if (activity.area case final area? when area.isNotEmpty)
              Text(l10n.agendaArea(area)),
            if (activity.notes case final notes? when notes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(notes),
            ],
            if (canEdit) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  context.push(
                    '/flats/${activity.flatId}/agenda/${activity.id}/edit',
                  );
                },
                icon: const Icon(Icons.edit_outlined),
                label: Text(l10n.agendaEdit),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
