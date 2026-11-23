import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/document.dart';
import '../domain/documents_repository.dart';

class FilePickerDocumentPicker implements DocumentPicker {
  @override
  Future<PickedDocument?> pick() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: allowedDocumentExtensions,
    );
    if (file == null) return null;
    return PickedDocument(name: file.name, bytes: await file.readAsBytes());
  }
}

class LauncherUrlOpener implements UrlOpener {
  @override
  Future<void> open(Uri url) async {
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw StateError('Could not open $url');
    }
  }
}
