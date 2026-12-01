import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatting/dates.dart';
import '../../../app/appearance_sheet.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/glow.dart';
import '../domain/flat.dart';
import 'flat_cover.dart';
import 'flat_labels.dart';
import 'flats_providers.dart';

class MyFlatsScreen extends ConsumerWidget {
  const MyFlatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flats = ref.watch(myFlatsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis pisos'),
        actions: [
          const AppearanceButton(),
          IconButton(
            tooltip: 'Unirme con código',
            icon: const Icon(Icons.group_add_outlined),
            onPressed: () => context.push('/join'),
          ),
          IconButton(
            tooltip: 'Perfil',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
      floatingActionButton: GlowButton(
        onPressed: () => context.push('/flats/new'),
        icon: Icons.add_home_outlined,
        label: 'Nuevo piso',
      ),
      body: AsyncContent(
        value: flats,
        onRetry: () => ref.invalidate(myFlatsProvider),
        builder: (value) => RefreshIndicator(
          onRefresh: () => ref.refresh(myFlatsProvider.future),
          child: _FlatList(flats: value),
        ),
      ),
    );
  }
}

class _FlatList extends StatelessWidget {
  const _FlatList({required this.flats});

  final List<MyFlat> flats;

  @override
  Widget build(BuildContext context) {
    final groups = groupMyFlats(flats);
    if (flats.isEmpty) {
      return EmptyState(
        icon: Icons.home_work_outlined,
        message:
            'Todavía no participas en ningún piso.\n'
            'Crea uno, o únete con el código que te pase un compañero.',
        actionLabel: 'Unirme con código',
        onAction: () => context.push('/join'),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
      children: [
        if (groups.active.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('No tienes pisos activos.'),
          ),
        for (final (index, flat) in groups.active.indexed)
          Entrance(
            key: ValueKey(flat.flat.id),
            index: index,
            child: FlatCard(flat: flat),
          ),
        if (groups.archived.isNotEmpty)
          ExpansionTile(
            title: Text('Archivados (${groups.archived.length})'),
            tilePadding: const EdgeInsets.symmetric(horizontal: 4),
            children: [
              for (final flat in groups.archived) FlatCard(flat: flat),
            ],
          ),
      ],
    );
  }
}

class FlatCard extends StatelessWidget {
  const FlatCard({super.key, required this.flat});

  final MyFlat flat;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final glow = GlowColors.of(context);
    final archived = flat.flat.isArchived;
    // Each flat keeps one magnet colour, derived from its id.
    final magnet =
        glow.memberColors[flat.flat.id.codeUnits.fold<int>(
              0,
              (hash, unit) => (hash * 31 + unit) & 0x7fffffff,
            ) %
            glow.memberColors.length];
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 7),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/flats/${flat.flat.id}'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Opacity(
                opacity: archived ? 0.45 : 1,
                child: flat.flat.coverPath == null
                    ? MemberOrb(color: magnet, name: flat.flat.title, size: 48)
                    : FlatCoverImage.thumbnail(flat: flat.flat),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(flat.flat.title, style: textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      flat.flat.address,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      formatDateRange(flat.flat.startDate, flat.flat.endDate),
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Chip(
                      label: Text(roleLabel(flat.role)),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
