class Profile {
  const Profile({required this.id, required this.displayName, this.avatarPath});

  final String id;

  /// The name flatmates see.
  final String displayName;

  /// Name of the photo in the profile-photos bucket; null shows the initial.
  final String? avatarPath;

  @override
  bool operator ==(Object other) =>
      other is Profile &&
      other.id == id &&
      other.displayName == displayName &&
      other.avatarPath == avatarPath;

  @override
  int get hashCode => Object.hash(id, displayName, avatarPath);

  @override
  String toString() => 'Profile($id, $displayName, $avatarPath)';
}
