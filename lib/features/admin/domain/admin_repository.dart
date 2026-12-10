import 'admin.dart';

/// What the app administrator can see and do. The server checks the role on
/// every call; the app only hides the section from everyone else.
abstract interface class AdminRepository {
  /// Whether the signed-in user is the app administrator.
  Future<bool> isAdmin();

  Future<AdminOverview> overview();

  /// Every account that was not deleted, newest first.
  Future<List<AdminUser>> users();

  /// Every flat, newest first.
  Future<List<AdminFlat>> flats();

  /// A blocked user can no longer sign in or open their flats.
  Future<void> setUserBlocked(String userId, {required bool blocked});

  Future<void> setFlatArchived(String flatId, {required bool archived});

  /// Removes the flat and everything in it.
  Future<void> deleteFlat(String flatId);
}
