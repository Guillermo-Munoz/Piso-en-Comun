import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/async_content.dart';
import '../../auth/presentation/auth_providers.dart';
import 'flat_labels.dart';
import 'flats_providers.dart';

class MembersScreen extends ConsumerWidget {
  const MembersScreen({super.key, required this.flatId});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(flatMembersProvider(flatId));
    final userId = ref.watch(currentUserProvider)?.id;

    return Scaffold(
      appBar: AppBar(title: const Text('Miembros')),
      body: AsyncContent(
        value: members,
        onRetry: () => ref.invalidate(flatMembersProvider(flatId)),
        builder: (value) => RefreshIndicator(
          onRefresh: () => ref.refresh(flatMembersProvider(flatId).future),
          child: ListView(
            children: [
              for (final member in value)
                ListTile(
                  leading: CircleAvatar(
                    child: Text(
                      member.displayName.isEmpty
                          ? '?'
                          : member.displayName.characters.first.toUpperCase(),
                    ),
                  ),
                  title: Text(
                    member.userId == userId
                        ? '${member.displayName} (tú)'
                        : member.displayName,
                  ),
                  subtitle: Text(roleLabel(member.role)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
