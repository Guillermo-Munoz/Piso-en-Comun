import 'package:piso_en_comun/core/photos/photo_picker.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/domain/flats_repository.dart';

/// In-memory [FlatsRepository]. Set [failNextFetchFlat] to make the next
/// fetchFlat throw, simulating a failed reload.
class FakeFlatsRepository implements FlatsRepository {
  FakeFlatsRepository({
    required this.myFlat,
    this.members = const [],
    this.otherFlats = const [],
  });

  MyFlat myFlat;
  List<FlatMember> members;

  /// Listed in "Mis pisos" after [myFlat].
  List<MyFlat> otherFlats;
  bool failNextFetchFlat = false;

  /// Drafts passed to [updateFlat], in order.
  final updatedDrafts = <FlatDraft>[];

  /// Cover operations, in order: `set <flatId>` or `remove <flatId>`.
  final coverCalls = <String>[];

  /// Thrown by [setCover] and [removeCover] when set.
  Object? coverError;

  @override
  Future<List<MyFlat>> fetchMyFlats(String userId) async => [
    myFlat,
    ...otherFlats,
  ];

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
  Future<Flat> updateFlat(FlatDraft draft) async {
    updatedDrafts.add(draft);
    return myFlat.flat;
  }

  @override
  Future<Flat> setArchived({
    required String flatId,
    required bool archived,
  }) async => myFlat.flat;

  @override
  Future<String> setCover(
    String flatId,
    PickedPhoto photo, {
    required void Function(double progress) onProgress,
  }) async {
    coverCalls.add('set $flatId');
    if (coverError case final error?) throw error;
    onProgress(0.5);
    onProgress(1);
    final path = '$flatId/cover-${coverCalls.length}';
    _setCoverPath(path);
    return path;
  }

  @override
  Future<void> removeCover(String flatId) async {
    coverCalls.add('remove $flatId');
    if (coverError case final error?) throw error;
    _setCoverPath(null);
  }

  @override
  Future<Uri> coverUrl(String coverPath) async =>
      Uri.parse('https://storage.test/$coverPath');

  void _setCoverPath(String? path) =>
      myFlat = MyFlat(flat: myFlat.flat.withCoverPath(path), role: myFlat.role);
}

Flat testFlat({bool archived = false, String? coverPath}) => Flat(
  id: 'flat-1',
  title: 'Piso Lavapiés',
  address: 'Calle Mayor 1',
  startDate: DateTime(2026, 9, 1),
  endDate: DateTime(2027, 6, 30),
  archivedAt: archived ? DateTime(2027, 7, 1) : null,
  coverPath: coverPath,
);
