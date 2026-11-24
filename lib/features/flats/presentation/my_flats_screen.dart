import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatting/dates.dart';
import '../../../core/widgets/async_content.dart';
import '../domain/flat.dart';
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/flats/new'),
        icon: const Icon(Icons.add_home_outlined),
        label: const Text('Nuevo piso'),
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
      // A scrollable empty state keeps pull-to-refresh working.
      return ListView(
        padding: const EdgeInsets.all(32),
        children: const [
          SizedBox(height: 48),
          Icon(Icons.home_work_outlined, size: 64),
          SizedBox(height: 16),
          Text(
            'Todavía no participas en ningún piso.\n'
            'Crea uno, o únete con el código que te pase un compañero.',
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        if (groups.active.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('No tienes pisos activos.'),
          ),
        for (final flat in groups.active) FlatCard(flat: flat),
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
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push('/flats/${flat.flat.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(flat.flat.title, style: textTheme.titleMedium),
                  ),
                  Chip(
                    label: Text(roleLabel(flat.role)),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              Text(flat.flat.address, style: textTheme.bodyMedium),
              const SizedBox(height: 4),
              Text(
                formatDateRange(flat.flat.startDate, flat.flat.endDate),
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
