import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/photos/photo_picker.dart';
import '../../../core/photos/photo_source_sheet.dart';
import '../../../core/photos/remote_photo.dart';
import '../../../core/widgets/glow.dart';
import '../../../l10n/l10n.dart';
import '../domain/flat.dart';
import 'flats_providers.dart';

/// The flat's cover photo, like a photo stuck on the fridge door: a wide
/// banner with card corners, or a small [FlatCoverImage.thumbnail] in place
/// of the flat's magnet. Shows nothing when the flat has no cover.
/// The widest a cover banner gets, so a desktop window does not show it
/// hundreds of pixels tall.
const maxCoverBannerWidth = 640.0;

class FlatCoverImage extends ConsumerWidget {
  /// A banner as wide as its parent, in [aspectRatio]. With [hero], the
  /// photo flies between the screens that show it this way: the flat's card
  /// in "Mis pisos" and the flat's home.
  FlatCoverImage({
    super.key,
    required Flat flat,
    this.aspectRatio = 16 / 9,
    bool hero = false,
    this.opacity = 1,
  }) : coverPath = flat.coverPath,
       title = flat.title,
       heroTag = hero ? 'flat-cover-${flat.id}' : null,
       size = null;

  /// A square of [size] pixels with slip corners.
  FlatCoverImage.thumbnail({
    super.key,
    required Flat flat,
    double this.size = 48,
  }) : coverPath = flat.coverPath,
       title = flat.title,
       aspectRatio = 1,
       heroTag = null,
       opacity = 1;

  final String? coverPath;
  final String title;
  final double aspectRatio;

  /// Null for the banner.
  final double? size;

  /// Null when the photo stays on its screen.
  final String? heroTag;

  /// Below 1 the photo is dimmed, as on an archived flat's card.
  final double opacity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = coverPath;
    if (path == null) return const SizedBox.shrink();
    final size = this.size;
    Widget photo = ClipRRect(
      borderRadius: BorderRadius.circular(size == null ? 16 : 12),
      child: RemotePhoto(
        // Null while signing, or if signing failed: a quiet placeholder.
        url: ref.watch(flatCoverUrlProvider(path)).value,
        semanticLabel: context.l10n.flatsCoverSemantics(title),
      ),
    );
    if (heroTag case final tag?) {
      photo = HeroMode(
        // With animations removed the photo stays on its screen while the
        // screens cross-fade.
        enabled: !reduceMotion(context),
        child: Hero(
          tag: tag,
          curve: glowCurve,
          flightShuttleBuilder: _flyCover,
          child: photo,
        ),
      );
    }
    if (opacity < 1) photo = Opacity(opacity: opacity, child: photo);
    if (size != null) return SizedBox.square(dimension: size, child: photo);
    // On a phone the banner spans the screen; on a desktop window it stops
    // at [maxCoverBannerWidth], centred, instead of growing as tall as the
    // window.
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxCoverBannerWidth),
        child: AspectRatio(aspectRatio: aspectRatio, child: photo),
      ),
    );
  }
}

/// The photo in flight, fading from one cover's opacity to the other's: it
/// leaves an archived flat's card as dim as it was shown there.
Widget _flyCover(
  BuildContext flightContext,
  Animation<double> animation,
  HeroFlightDirection direction,
  BuildContext fromHeroContext,
  BuildContext toHeroContext,
) {
  double opacityAt(BuildContext hero) =>
      hero.findAncestorWidgetOfExactType<FlatCoverImage>()?.opacity ?? 1;
  // Both ways the animation runs from the lower screen (0) to the upper one
  // (1): a push leaves the lower screen, a pop lands on it.
  final (lower, upper) = direction == HeroFlightDirection.push
      ? (fromHeroContext, toHeroContext)
      : (toHeroContext, fromHeroContext);
  return FadeTransition(
    opacity: Tween(
      begin: opacityAt(lower),
      end: opacityAt(upper),
    ).animate(animation),
    child: (toHeroContext.widget as Hero).child,
  );
}

/// Asks for a photo (camera or gallery) and makes it [flat]'s cover,
/// reporting the upload through [onProgress]. Returns the new cover path, or
/// null when the user cancels. Errors are left to the caller to explain.
Future<String?> pickAndUploadCover(
  BuildContext context,
  WidgetRef ref,
  Flat flat, {
  required void Function(double progress) onProgress,
}) async {
  final source = await showPhotoSourceSheet(context);
  if (source == null || !context.mounted) return null;
  final photo = await ref.read(photoPickerProvider).pick(source);
  if (photo == null) return null;
  onProgress(0);
  final path = await ref
      .read(flatsRepositoryProvider)
      .setCover(flat.id, photo, onProgress: onProgress);
  refreshFlat(ref, flat.id);
  return path;
}
