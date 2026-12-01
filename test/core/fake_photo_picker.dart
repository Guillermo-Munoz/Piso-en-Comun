import 'dart:typed_data';

import 'package:piso_en_comun/core/photos/photo_picker.dart';

/// [PhotoPicker] for tests: returns [photo] (null means the user cancelled)
/// and records the sources asked for.
class FakePhotoPicker implements PhotoPicker {
  FakePhotoPicker([this.photo]);

  PickedPhoto? photo;
  final sources = <PhotoSource>[];

  @override
  Future<PickedPhoto?> pick(PhotoSource source) async {
    sources.add(source);
    return photo;
  }
}

/// A small fake JPEG of [size] bytes.
PickedPhoto testPhoto({int size = 2048}) =>
    PickedPhoto(bytes: Uint8List(size), mimeType: 'image/jpeg');
