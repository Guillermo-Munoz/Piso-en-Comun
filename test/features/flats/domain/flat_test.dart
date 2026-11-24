import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';

Flat _flat(String id, DateTime start, {bool archived = false}) => Flat(
  id: id,
  title: 'Piso $id',
  address: 'Calle $id',
  startDate: start,
  endDate: start.add(const Duration(days: 300)),
  archivedAt: archived ? DateTime(2027, 7, 1) : null,
);

void main() {
  group('FlatPermissions follow the role table of the brief', () {
    test('owner can do everything while the flat is active', () {
      const p = FlatPermissions(role: FlatRole.owner, archived: false);
      expect(p.canEditFlat, isTrue);
      expect(p.canManageInvitations, isTrue);
      expect(p.canChangeRoles, isTrue);
      expect(p.canArchive, isTrue);
      expect(p.canCreateContent, isTrue);
      expect(p.canEditItem(createdBy: 'ana', userId: 'paula'), isTrue);
    });

    test('editor creates content and edits only what they created', () {
      const p = FlatPermissions(role: FlatRole.editor, archived: false);
      expect(p.canCreateContent, isTrue);
      expect(p.canEditItem(createdBy: 'ana', userId: 'ana'), isTrue);
      expect(p.canEditItem(createdBy: 'paula', userId: 'ana'), isFalse);
      expect(p.canEditFlat, isFalse);
      expect(p.canManageInvitations, isFalse);
      expect(p.canChangeRoles, isFalse);
      expect(p.canArchive, isFalse);
    });

    test('reader only reads', () {
      const p = FlatPermissions(role: FlatRole.reader, archived: false);
      expect(p.canCreateContent, isFalse);
      expect(p.canEditItem(createdBy: 'marcos', userId: 'marcos'), isFalse);
      expect(p.canEditFlat, isFalse);
      expect(p.canArchive, isFalse);
    });

    test('an archived flat is read-only; only the owner can reactivate it', () {
      const owner = FlatPermissions(role: FlatRole.owner, archived: true);
      expect(owner.canArchive, isTrue);
      expect(owner.canEditFlat, isFalse);
      expect(owner.canCreateContent, isFalse);
      expect(owner.canManageInvitations, isFalse);
      expect(owner.canEditItem(createdBy: 'paula', userId: 'paula'), isFalse);

      const editor = FlatPermissions(role: FlatRole.editor, archived: true);
      expect(editor.canCreateContent, isFalse);
    });
  });

  test('FlatRole parses the database values', () {
    expect(FlatRole.parse('owner'), FlatRole.owner);
    expect(FlatRole.parse('editor'), FlatRole.editor);
    expect(FlatRole.parse('reader'), FlatRole.reader);
    expect(() => FlatRole.parse('admin'), throwsArgumentError);
  });

  test('Mis pisos: active flats by start date, archived ones apart', () {
    final flats = [
      MyFlat(flat: _flat('c', DateTime(2027, 1, 1)), role: FlatRole.reader),
      MyFlat(
        flat: _flat('old', DateTime(2025, 9, 1), archived: true),
        role: FlatRole.owner,
      ),
      MyFlat(flat: _flat('a', DateTime(2026, 9, 1)), role: FlatRole.owner),
      MyFlat(flat: _flat('b', DateTime(2026, 10, 1)), role: FlatRole.editor),
    ];

    final groups = groupMyFlats(flats);

    expect(groups.active.map((f) => f.flat.id), ['a', 'b', 'c']);
    expect(groups.archived.map((f) => f.flat.id), ['old']);
  });
}
