import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/domain/flats_repository.dart';

/// In-memory [FlatsRepository]. Set [failNextFetchFlat] to make the next
/// fetchFlat throw, simulating a failed reload.
class FakeFlatsRepository implements FlatsRepository {
  FakeFlatsRepository({required this.myFlat, this.members = const []});

  MyFlat myFlat;
  List<FlatMember> members;
  bool failNextFetchFlat = false;

  @override
  Future<List<MyFlat>> fetchMyFlats(String userId) async => [myFlat];

  @override
  Future<MyFlat> fetchFlat({
    required String flatId,
    required String userId,
  }) async {
    if (failNextFetchFlat) {
      failNextFetchFlat = false;
      throw StateError('reload failed');
    }
    return myFlat;
  }

  @override
  Future<List<FlatMember>> fetchMembers(String flatId) async => members;

  @override
  Future<Flat> createFlat(FlatDraft draft) async => myFlat.flat;

  @override
  Future<Flat> updateFlat(FlatDraft draft) async => myFlat.flat;

  @override
  Future<Flat> setArchived({
    required String flatId,
    required bool archived,
  }) async => myFlat.flat;
}

Flat testFlat({bool archived = false}) => Flat(
  id: 'flat-1',
  title: 'Piso Lavapiés',
  address: 'Calle Mayor 1',
  startDate: DateTime(2026, 9, 1),
  endDate: DateTime(2027, 6, 30),
  archivedAt: archived ? DateTime(2027, 7, 1) : null,
);
