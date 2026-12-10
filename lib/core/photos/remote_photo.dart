import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';

/// A photo from a private bucket, shown through a signed [url].
///
/// While [url] is null (still being signed) or the image loads, it shows a
/// quiet placeholder; a failed load shows a broken-image icon instead of an
/// error, since the rest of the screen still works.
class RemotePhoto extends StatelessWidget {
  const RemotePhoto({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.semanticLabel,
  });

  final Uri? url;
  final BoxFit fit;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
    );
    final url = this.url;
    if (url == null) return placeholder;
    return Image.network(
      url.toString(),
      fit: fit,
      semanticLabel: semanticLabel,
      // Image.network caches by URL, so callers keep a signed URL in their
      // provider state instead of signing a new one on every build.
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : placeholder,
      errorBuilder: (context, error, stackTrace) => ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Center(
          child: Icon(
            Icons.broken_image_outlined,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            semanticLabel: context.l10n.corePhotoLoadFailed,
          ),
        ),
      ),
    );
  }
}
