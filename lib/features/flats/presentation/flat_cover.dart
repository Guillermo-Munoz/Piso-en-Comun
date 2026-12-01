import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/photos/remote_photo.dart';
import '../domain/flat.dart';
import 'flats_providers.dart';

/// The flat's cover photo, like a photo stuck on the fridge door: a wide
/// banner with card corners, or a small [FlatCoverImage.thumbnail] in place
/// of the flat's magnet. Shows nothing when the flat has no cover.
class FlatCoverImage extends ConsumerWidget {
  /// A banner as wide as its parent, in [aspectRatio].
  FlatCoverImage({super.key, required Flat flat, this.aspectRatio = 16 / 9})
    : coverPath = flat.coverPath,
      title = flat.title,
      size = null;

  /// A square of [size] pixels with slip corners.
  FlatCoverImage.thumbnail({
    super.key,
    required Flat flat,
    double this.size = 48,
  }) : coverPath = flat.coverPath,
       title = flat.title,
       aspectRatio = 1;

  final String? coverPath;
  final String title;
  final double aspectRatio;

  /// Null for the banner.
  final double? size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = coverPath;
    if (path == null) return const SizedBox.shrink();
    final size = this.size;
    final photo = ClipRRect(
      borderRadius: BorderRadius.circular(size == null ? 16 : 12),
      child: RemotePhoto(
        // Null while signing, or if signing failed: a quiet placeholder.
        url: ref.watch(flatCoverUrlProvider(path)).value,
        semanticLabel: 'Foto de portada de $title',
      ),
    );
    return size == null
        ? AspectRatio(aspectRatio: aspectRatio, child: photo)
        : SizedBox.square(dimension: size, child: photo);
  }
}
