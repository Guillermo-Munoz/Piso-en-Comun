import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/platform_adapters.dart';
import '../data/supabase_documents_repository.dart';
import '../domain/document.dart';
import '../domain/documents_repository.dart';

final documentsRepositoryProvider = Provider<DocumentsRepository>(
  (ref) => SupabaseDocumentsRepository(Supabase.instance.client),
);

final documentPickerProvider = Provider<DocumentPicker>(
  (ref) => FilePickerDocumentPicker(),
);

final urlOpenerProvider = Provider<UrlOpener>((ref) => LauncherUrlOpener());

final documentsProvider = FutureProvider.autoDispose
    .family<List<FlatDocument>, String>((ref, flatId) async {
      ref.watch(currentUserProvider);
      return ref.watch(documentsRepositoryProvider).fetchDocuments(flatId);
    });
