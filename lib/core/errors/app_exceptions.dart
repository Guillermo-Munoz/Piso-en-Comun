/// The record does not exist or the user can no longer see it (RLS hides
/// rows the user has no access to, so both cases look the same).
class NotFoundException implements Exception {
  const NotFoundException();

  @override
  String toString() => 'NotFoundException';
}
