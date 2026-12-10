import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/errors/error_view.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/glow.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../../l10n/l10n.dart';
import '../../invitations/domain/invitation.dart';
import '../../invitations/presentation/invitation_labels.dart';
import '../../invitations/presentation/invitations_providers.dart';
import '../../profile/presentation/member_avatar.dart';
import '../domain/flat.dart';
import 'flat_labels.dart';
import 'flats_providers.dart';

class MembersScreen extends ConsumerWidget {
  const MembersScreen({super.key, required this.flatId});

  final String flatId;

  void _reload(WidgetRef ref) {
    ref.invalidate(flatMembersProvider(flatId));
    ref.invalidate(flatInvitationsProvider(flatId));
    ref.invalidate(flatProvider(flatId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(flatMembersProvider(flatId));
    final permissions = ref.watch(flatProvider(flatId)).value?.permissions;

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.flatsMembers)),
      floatingActionButton: permissions?.canManageInvitations ?? false
          ? GlowButton(
              onPressed: () => context.push('/flats/$flatId/invite'),
              icon: Icons.person_add_alt_1_outlined,
              label: context.l10n.flatsInvite,
            )
          : null,
      body: AsyncContent(
        value: members,
        onRetry: () => _reload(ref),
        builder: (value) {
          final memberColors = GlowColors.of(context).memberColorsFor(value);
          return RefreshIndicator(
            // Keep the spinner until the members are reloaded.
            onRefresh: () {
              _reload(ref);
              return ref.read(flatMembersProvider(flatId).future);
            },
            child: ListView(
              padding: centeredPadding(context, side: 0, bottom: 96),
              children: [
                for (final member in value)
                  _MemberTile(
                    flatId: flatId,
                    member: member,
                    canChangeRole: permissions?.canChangeRoles ?? false,
                    color: memberColors[member.userId]!,
                  ),
                if (permissions?.canManageInvitations ?? false)
                  _InvitationsSection(flatId: flatId),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MemberTile extends ConsumerStatefulWidget {
  const _MemberTile({
    required this.flatId,
    required this.member,
    required this.canChangeRole,
    required this.color,
  });

  final String flatId;
  final FlatMember member;
  final bool canChangeRole;

  /// The member's colour in this flat, ringing their photo or initial.
  final Color color;

  @override
  ConsumerState<_MemberTile> createState() => _MemberTileState();
}

class _MemberTileState extends ConsumerState<_MemberTile> {
  bool _saving = false;

  Future<void> _changeRole(FlatRole role) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(invitationsRepositoryProvider)
          .changeMemberRole(
            flatId: widget.flatId,
            userId: widget.member.userId,
            role: role,
          );
      if (!mounted) return;
      ref.invalidate(flatMembersProvider(widget.flatId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.flatsRoleChanged(widget.member.displayName, role.name),
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(userMessageFor(error))));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    final isMe = member.userId == ref.watch(currentUserProvider)?.id;
    final canChange =
        widget.canChangeRole && member.role != FlatRole.owner && !isMe;

    return ListTile(
      leading: MemberAvatar(
        color: widget.color,
        name: member.displayName,
        avatarPath: member.avatarPath,
        size: 40,
      ),
      title: Text(
        isMe
            ? context.l10n.flatsMemberIsMe(member.displayName)
            : member.displayName,
      ),
      subtitle: Text(roleLabel(member.role, context.l10n)),
      trailing: canChange
          ? PopupMenuButton<FlatRole>(
              tooltip: context.l10n.flatsChangeRoleOf(member.displayName),
              enabled: !_saving,
              onSelected: _changeRole,
              itemBuilder: (context) => [
                if (member.role != FlatRole.editor)
                  PopupMenuItem(
                    value: FlatRole.editor,
                    child: Text(context.l10n.flatsMakeEditor),
                  ),
                if (member.role != FlatRole.reader)
                  PopupMenuItem(
                    value: FlatRole.reader,
                    child: Text(context.l10n.flatsMakeReader),
                  ),
              ],
            )
          : null,
    );
  }
}

class _InvitationsSection extends ConsumerWidget {
  const _InvitationsSection({required this.flatId});

  final String flatId;

  Future<void> _revoke(
    BuildContext context,
    WidgetRef ref,
    Invitation invitation,
  ) async {
    try {
      await ref.read(invitationsRepositoryProvider).revoke(invitation.id);
      ref.invalidate(flatInvitationsProvider(flatId));
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(userMessageFor(error))));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invitations = ref.watch(flatInvitationsProvider(flatId));
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(
            context.l10n.flatsInvitations,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        switch (invitations) {
          AsyncValue(value: final List<Invitation> value) when value.isEmpty =>
            ListTile(title: Text(context.l10n.flatsNoInvitations)),
          AsyncValue(value: final List<Invitation> value) => Column(
            children: [
              for (final invitation in value)
                ListTile(
                  title: Text(
                    invitation.email ?? context.l10n.invitationsQrTitle,
                  ),
                  subtitle: Text(
                    '${roleLabel(invitation.role, context.l10n)} · '
                    '${invitationStatusLabel(invitation.statusAt(now), context.l10n)} · '
                    '${context.l10n.flatsInvitationExpires(formatDate(invitation.expiresAt))}',
                  ),
                  trailing: invitation.statusAt(now) == InvitationStatus.pending
                      ? TextButton(
                          onPressed: () => _revoke(context, ref, invitation),
                          child: Text(context.l10n.flatsRevoke),
                        )
                      : null,
                ),
            ],
          ),
          AsyncError(:final error) => ListTile(
            title: Text(userMessageFor(error)),
            trailing: TextButton(
              onPressed: () => ref.invalidate(flatInvitationsProvider(flatId)),
              child: Text(context.l10n.coreRetry),
            ),
          ),
          _ => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
        },
      ],
    );
  }
}
