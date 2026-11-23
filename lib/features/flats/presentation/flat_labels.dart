import '../domain/flat.dart';

String roleLabel(FlatRole role) => switch (role) {
  FlatRole.owner => 'Propietario',
  FlatRole.editor => 'Editor',
  FlatRole.reader => 'Lector',
};
