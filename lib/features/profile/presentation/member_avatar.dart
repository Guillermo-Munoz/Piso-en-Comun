import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/photos/remote_photo.dart';
import '../../../core/widgets/glow.dart';
import 'profile_providers.dart';

/// A member's [MemberOrb] with their profile photo inside when they have
/// one ([avatarPath]), else their initial. The signed URL is kept per path
/// by [profilePhotoUrlProvider], so rebuilds do not sign it again.
class MemberAvatar extends ConsumerWidget {
  const MemberAvatar({
    super.key,
    required this.color,
    required this.name,
    required this.avatarPath,
    this.size = 44,
  });

  final Color color;
  final String name;
  final String? avatarPath;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = avatarPath;
    // While signing, or if signing failed, the initial stays.
    final url = path == null
        ? null
        : ref.watch(profilePhotoUrlProvider(path)).value;
    return MemberOrb(
      color: color,
      name: name,
      size: size,
      photo: url == null ? null : RemotePhoto(url: url),
    );
  }
}
