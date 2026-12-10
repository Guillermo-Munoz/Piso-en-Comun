import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatting/dates.dart';
import '../../../app/appearance_sheet.dart';
import '../../../app/language_sheet.dart';
import '../../../app/theme.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/connection_recovery.dart';
import '../../../core/widgets/glow.dart';
import '../../../l10n/l10n.dart';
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
        title: Text(context.l10n.flatsMyFlatsTitle),
        actions: [
          const AppearanceButton(),
          const LanguageButton(),
          IconButton(
            tooltip: context.l10n.flatsJoinWithCode,
            icon: const Icon(Icons.group_add_outlined),
            onPressed: () => context.push('/join'),
          ),
          IconButton(
            tooltip: context.l10n.profileTitle,
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
      // Centred and floating above the bottom edge, in reach of either thumb.
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: GlowButton(
          onPressed: () => context.push('/flats/new'),
          icon: Icons.add_home_outlined,
          label: context.l10n.flatsNewFlat,
        ),
      ),
      body: ConnectionRecovery(
        provider: myFlatsProvider,
        onReload: () => ref.invalidate(myFlatsProvider),
        recoveredMessage: context.l10n.flatsListRecovered,
        child: AsyncContent(
          value: flats,
          onRetry: () => ref.invalidate(myFlatsProvider),
          builder: (value) => RefreshIndicator(
            onRefresh: () => ref.refresh(myFlatsProvider.future),
            child: _FlatList(flats: value),
          ),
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
        message: context.l10n.flatsEmpty,
        actionLabel: context.l10n.flatsJoinWithCode,
        onAction: () => context.push('/join'),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final side = centeredInset(
          constraints.maxWidth,
          maxWidth: _FlatGrid.maxWidth,
        );
        final width = constraints.maxWidth - 2 * side;
        return ListView(
          padding: EdgeInsets.fromLTRB(side, 8, side, 112),
          children: [
            if (groups.active.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(context.l10n.flatsNoActive),
              ),
            _FlatGrid(
              width: width,
              children: [
                for (final (index, flat) in groups.active.indexed)
                  Entrance(
                    key: ValueKey(flat.flat.id),
                    index: index,
                    child: FlatCard(flat: flat),
                  ),
              ],
            ),
            if (groups.archived.isNotEmpty)
              ExpansionTile(
                title: Text(
                  context.l10n.flatsArchivedCount(groups.archived.length),
                ),
                tilePadding: const EdgeInsets.symmetric(horizontal: 4),
                children: [
                  _FlatGrid(
                    width: width,
                    children: [
                      for (final flat in groups.archived) FlatCard(flat: flat),
                    ],
                  ),
                ],
              ),
          ],
        );
      },
    );
  }
}

/// One card per row on a phone; on a wider window, up to three side by
/// side instead of one stretched card.
class _FlatGrid extends StatelessWidget {
  const _FlatGrid({required this.width, required this.children});

  static const minCardWidth = 340.0;
  static const gap = 16.0;
  static const maxColumns = 3;

  /// Three cards of comfortable width; past it the grid stays centred.
  static const maxWidth = maxColumns * 380.0 + (maxColumns - 1) * gap;

  final double width;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final columns = ((width + gap) / (minCardWidth + gap)).floor().clamp(
      1,
      maxColumns,
    );
    if (columns == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
    }
    final cardWidth = (width - gap * (columns - 1)) / columns;
    return Wrap(
      // A short last row stays centred, under the new flat button.
      alignment: WrapAlignment.center,
      spacing: gap,
      children: [
        for (final child in children) SizedBox(width: cardWidth, child: child),
      ],
    );
  }
}

class FlatCard extends ConsumerStatefulWidget {
  const FlatCard({super.key, required this.flat});

  final MyFlat flat;

  @override
  ConsumerState<FlatCard> createState() => _FlatCardState();
}

class _FlatCardState extends ConsumerState<FlatCard> {
  /// Upload progress while the owner changes the photo from the card.
  double? _progress;

  Future<void> _changePhoto() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await pickAndUploadCover(
        context,
        ref,
        widget.flat.flat,
        onProgress: (value) {
          if (mounted) setState(() => _progress = value);
        },
      );
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(userMessageFor(error))));
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final flat = widget.flat;
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final glow = GlowColors.of(context);
    final archived = flat.flat.isArchived;
    final hasCover = flat.flat.coverPath != null;
    final canChangePhoto = flat.permissions.canEditFlat;
    // Each flat keeps one magnet colour, derived from its id.
    final magnet =
        glow.memberColors[flat.flat.id.codeUnits.fold<int>(
              0,
              (hash, unit) => (hash * 31 + unit) & 0x7fffffff,
            ) %
            glow.memberColors.length];
    final photoButton = IconButton.filledTonal(
      tooltip: hasCover
          ? context.l10n.profileChangePhoto
          : context.l10n.flatsAddPhoto,
      onPressed: _progress == null ? _changePhoto : null,
      icon: const Icon(Icons.add_a_photo_outlined),
    );
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 7),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/flats/${flat.flat.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The flat's photo, stuck on the door across the whole card.
            if (hasCover)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: Stack(
                  children: [
                    FlatCoverImage(
                      flat: flat.flat,
                      hero: true,
                      // A short strip, so the card stays about the flat.
                      aspectRatio: 2,
                      opacity: archived ? 0.45 : 1,
                    ),
                    if (canChangePhoto)
                      Positioned(top: 8, right: 8, child: photoButton),
                  ],
                ),
              ),
            if (_progress case final progress?)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: LinearProgressIndicator(value: progress),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!hasCover) ...[
                    Opacity(
                      opacity: archived ? 0.45 : 1,
                      child: MemberOrb(
                        color: magnet,
                        name: flat.flat.title,
                        size: 48,
                      ),
                    ),
                    const SizedBox(width: 16),
                  ],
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
                          formatDateRange(
                            flat.flat.startDate,
                            flat.flat.endDate,
                          ),
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Chip(
                          label: Text(roleLabel(flat.role, context.l10n)),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  ),
                  if (!hasCover && canChangePhoto) photoButton,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
