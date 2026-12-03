import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

enum PhotoSource { camera, gallery }

/// MIME types the photo buckets accept.
const allowedPhotoMimeTypes = {'image/jpeg', 'image/png', 'image/webp'};

/// A photo taken or chosen on the phone, already scaled down.
class PickedPhoto {
  const PickedPhoto({required this.bytes, required this.mimeType});

  final Uint8List bytes;
  final String mimeType;
}

abstract interface class PhotoPicker {
  /// Returns null when the user cancels.
  Future<PickedPhoto?> pick(PhotoSource source);
}

/// Picks with the system camera or gallery and scales the photo down on the
/// phone, so a 12 MP picture uploads in a few hundred KB.
class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker({ImagePicker? picker, this.maxSide = defaultMaxSide})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Longest side kept for flat covers and breakdown photos, in pixels.
  static const defaultMaxSide = 1600.0;

  /// Longest side kept for profile photos, which only show in small discs.
  static const avatarMaxSide = 512.0;

  /// Longest side kept, in pixels.
  final double maxSide;

  @override
  Future<PickedPhoto?> pick(PhotoSource source) async {
    final file = await _picker.pickImage(
      source: switch (source) {
        PhotoSource.camera => ImageSource.camera,
        PhotoSource.gallery => ImageSource.gallery,
      },
      maxWidth: maxSide,
      maxHeight: maxSide,
      imageQuality: 80,
    );
    if (file == null) return null;
    return PickedPhoto(
      bytes: await file.readAsBytes(),
      mimeType: photoMimeType(file.mimeType, file.name),
    );
  }
}

/// The picker's MIME type when it gives one, else the one the file name
/// implies. Scaled photos come back as JPEG unless the original was PNG.
String photoMimeType(String? reported, String name) {
  if (reported != null && allowedPhotoMimeTypes.contains(reported)) {
    return reported;
  }
  final lower = name.toLowerCase();
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  return 'image/jpeg';
}

/// Picker for flat covers and breakdown photos.
final photoPickerProvider = Provider<PhotoPicker>(
  (ref) => ImagePickerPhotoPicker(),
);

/// Picker for profile photos: smaller, since they only show in discs.
final avatarPhotoPickerProvider = Provider<PhotoPicker>(
  (ref) =>
      ImagePickerPhotoPicker(maxSide: ImagePickerPhotoPicker.avatarMaxSide),
);
