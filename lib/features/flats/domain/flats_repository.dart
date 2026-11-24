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
}
