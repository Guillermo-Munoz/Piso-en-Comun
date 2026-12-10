import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import 'photo_picker.dart';

/// Asks where the photo comes from. Returns null when dismissed.
Future<PhotoSource?> showPhotoSourceSheet(BuildContext context) =>
    showModalBottomSheet<PhotoSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(context.l10n.corePhotoTake),
              onTap: () => Navigator.of(context).pop(PhotoSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(context.l10n.corePhotoFromGallery),
              onTap: () => Navigator.of(context).pop(PhotoSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
