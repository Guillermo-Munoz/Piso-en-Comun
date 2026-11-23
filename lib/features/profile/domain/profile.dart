class Profile {
  const Profile({required this.id, required this.displayName});

  final String id;

  /// The name flatmates see.
  final String displayName;

  @override
  bool operator ==(Object other) =>
      other is Profile && other.id == id && other.displayName == displayName;

  @override
  int get hashCode => Object.hash(id, displayName);

  @override
  String toString() => 'Profile($id, $displayName)';
}
