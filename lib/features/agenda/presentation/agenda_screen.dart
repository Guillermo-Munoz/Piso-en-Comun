import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatting/dates.dart';
import '../../../core/widgets/async_content.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../flats/domain/flat.dart';
import '../../flats/presentation/flats_providers.dart';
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
    // Without a selected day, open on the next activity (or the last one).
    final upcoming = activities.where((a) => !a.date.isBefore(today));
    var initial =
        _day ??
        (upcoming.isNotEmpty
            ? upcoming.first.date
            : activities.isNotEmpty
            ? activities.last.date
            : today);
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

  String _emptyMessage() {
    final category = _category == null
        ? ''
        : ' de ${categoryLabel(_category!).toLowerCase()}';
    final day = _day == null ? '' : ' el ${formatLongDate(_day!)}';
    if (category.isEmpty && day.isEmpty) {
      return 'Todavía no hay actividades en la agenda.';
    }
    return 'No hay actividades$category$day.';
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(agendaLiveUpdatesProvider(widget.flatId));
    final activities = ref.watch(activitiesProvider(widget.flatId));
    final myFlat = ref.watch(flatProvider(widget.flatId)).value;
    final permissions = myFlat?.permissions;
    final sorted = groupAgenda(activities.value ?? const [])
        .expand((d) => d.activities)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Agenda'),
        actions: [
          IconButton(
            tooltip: 'Elegir día',
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: () => _pickDay(myFlat?.flat, sorted),
          ),
        ],
      ),
      floatingActionButton: permissions?.canCreateContent ?? false
          ? FloatingActionButton.extended(
              onPressed: () =>
                  context.push('/flats/${widget.flatId}/agenda/new'),
              icon: const Icon(Icons.add),
              label: const Text('Nueva actividad'),
            )
          : null,
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                if (_day case final day?)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InputChip(
                      avatar: const Icon(Icons.event, size: 18),
                      label: Text(formatLongDate(day)),
                      onDeleted: () => setState(() => _day = null),
                      deleteButtonTooltipMessage: 'Ver todos los días',
                    ),
                  ),
                for (final category in ActivityCategory.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      avatar: Icon(categoryIcon(category), size: 18),
                      label: Text(categoryShortLabel(category)),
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
                      ? ListView(
                          padding: const EdgeInsets.all(32),
                          children: [
                            const Icon(Icons.event_busy_outlined, size: 56),
                            const SizedBox(height: 16),
                            Text(_emptyMessage(), textAlign: TextAlign.center),
                          ],
                        )
                      : ListView(
                          padding: const EdgeInsets.only(bottom: 96),
                          children: [
                            for (final day in days) ...[
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  16,
                                  16,
                                  4,
                                ),
                                child: Text(
                                  formatLongDate(day.date),
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              for (final activity in day.activities)
                                _ActivityTile(
                                  activity: activity,
                                  permissions: permissions,
                                ),
                            ],
                          ],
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

class _ActivityTile extends ConsumerWidget {
  const _ActivityTile({required this.activity, required this.permissions});

  final Activity activity;
  final FlatPermissions? permissions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserProvider)?.id ?? '';
    final canEdit =
        permissions?.canEditItem(
          createdBy: activity.createdBy,
          userId: userId,
        ) ??
        false;
    final details = [
      timeRangeLabel(activity),
      categoryLabel(activity.category),
      if (activity.area case final area? when area.isNotEmpty) area,
    ].join(' · ');

    return ListTile(
      leading: Icon(categoryIcon(activity.category)),
      title: Text(activity.title),
      subtitle: Text(details),
      trailing: canEdit ? const Icon(Icons.edit_outlined) : null,
      onTap: () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (context) =>
            _ActivityDetails(activity: activity, canEdit: canEdit),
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
            Text(categoryLabel(activity.category)),
            if (activity.area case final area? when area.isNotEmpty)
              Text('Zona: $area'),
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
                label: const Text('Editar'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
