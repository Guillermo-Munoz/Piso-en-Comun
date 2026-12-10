import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'admin_providers.dart';

/// Opens the administration section. Only the app administrator sees it;
/// for anyone else, or while the role is checked, it takes no space.
class AdminEntryTile extends ConsumerWidget {
  const AdminEntryTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(isAppAdminProvider).value != true) {
      return const SizedBox.shrink();
    }
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.admin_panel_settings_outlined),
      title: const Text('Administración'),
      subtitle: const Text('Usuarios, pisos y moderación'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push('/admin'),
    );
  }
}
