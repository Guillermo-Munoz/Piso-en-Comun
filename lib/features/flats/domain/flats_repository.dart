import '../../../core/photos/photo_picker.dart';
import 'flat.dart';

abstract interface class FlatsRepository {
  /// Flats the user belongs to, with their role in each.
  Future<List<MyFlat>> fetchMyFlats(String userId);

  Future<MyFlat> fetchFlat({required String flatId, required String userId});

  Future<List<FlatMember>> fetchMembers(String flatId);

  /// Creates the flat with the user as owner. Repeating the call with the
  /// same draft id returns the same flat.
  Future<Flat> createFlat(FlatDraft draft);

  Future<Flat> updateFlat(FlatDraft draft);

  Future<Flat> setArchived({required String flatId, required bool archived});

  /// Uploads [photo] as the cover of [flatId] (owner of an active flat
  /// only), reporting upload progress from 0 to 1, and removes the cover it
  /// replaces. Returns the new cover path.
  Future<String> setCover(
    String flatId,
    PickedPhoto photo, {
    required void Function(double progress) onProgress,
  });

  /// Removes the cover of [flatId] and its file.
  Future<void> removeCover(String flatId);

  /// A URL to show the cover at [coverPath], valid for one hour.
  Future<Uri> coverUrl(String coverPath);
}
