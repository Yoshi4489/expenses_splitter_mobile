import 'package:expenses_splitter/core/widgets/default_app_bar.dart';
import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/groups/data/group_detail_model.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:expenses_splitter/features/invitations/application/invitation_controller.dart';
import 'package:expenses_splitter/features/invitations/data/invitation_model.dart';
import 'package:expenses_splitter/features/invitations/data/invitation_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class InviteGroupScreen extends ConsumerStatefulWidget {
  const InviteGroupScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<InviteGroupScreen> createState() => _InviteGroupScreenState();
}

class _InviteGroupScreenState extends ConsumerState<InviteGroupScreen> {
  String _query = '';
  String? _latestCode;

  @override
  Widget build(BuildContext context) {
    ref.listen(invitationControllerProvider, (previous, next) {
      if (next case AsyncError(:final error)) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_errorMessage(error))));
      }
    });
    final detail = ref.watch(groupDetailProvider(widget.groupId));
    final invitations = ref.watch(groupInvitationsProvider(widget.groupId));
    final action = ref.watch(invitationControllerProvider);

    return Scaffold(
      appBar: const DefaultAppBar(title: 'Invite People'),
      body: SafeArea(
        top: false,
        child: detail.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: OutlinedButton.icon(
              onPressed: () =>
                  ref.invalidate(groupDetailProvider(widget.groupId)),
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ),
          data: (value) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
            children: [
              Text(
                'Share a free invite code',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              const Text(
                'Anyone with the code can join during the next seven days.',
              ),
              const SizedBox(height: 14),
              if (_latestCode != null)
                _CodeCard(code: _latestCode!, groupName: value.group.name)
              else
                FilledButton.icon(
                  key: const Key('generateInviteCode'),
                  onPressed: action.isLoading
                      ? null
                      : () => _generateCode(value),
                  icon: const Icon(Icons.link),
                  label: const Text('Generate Invite Code'),
                ),
              const SizedBox(height: 28),
              Text(
                'Invite a SplitShare user',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('userSearch'),
                decoration: const InputDecoration(
                  hintText: 'Search by name or username',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (value) => setState(() => _query = value.trim()),
              ),
              const SizedBox(height: 10),
              _SearchResults(
                detail: value,
                query: _query,
                busy: action.isLoading,
                onInvite: _inviteUser,
              ),
              const SizedBox(height: 26),
              Text(
                'Active invitations',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              invitations.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) =>
                    const Text('Active invitations could not be loaded.'),
                data: (items) => items.isEmpty
                    ? const Text('No active invitations yet.')
                    : Card(
                        child: Column(
                          children: items
                              .map(
                                (invitation) => ListTile(
                                  leading: Icon(
                                    invitation.isTargeted
                                        ? Icons.person_outline
                                        : Icons.link,
                                  ),
                                  title: Text(
                                    invitation.invitee?.fullName ??
                                        invitation.invitee?.username ??
                                        'Share code ${invitation.code}',
                                  ),
                                  subtitle: Text(
                                    'Expires ${_date(invitation.expiresAt)}',
                                  ),
                                  trailing: IconButton(
                                    tooltip: 'Cancel invitation',
                                    onPressed: action.isLoading
                                        ? null
                                        : () => _cancel(invitation),
                                    icon: const Icon(Icons.close),
                                  ),
                                ),
                              )
                              .toList(growable: false),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _generateCode(GroupDetailModel detail) async {
    final invitation = await ref
        .read(invitationControllerProvider.notifier)
        .createInvitation(detail.group.id);
    if (!mounted || invitation == null) return;
    setState(() => _latestCode = invitation.code);
    ref.invalidate(groupInvitationsProvider(widget.groupId));
  }

  Future<void> _inviteUser(ProfileModel profile) async {
    final invitation = await ref
        .read(invitationControllerProvider.notifier)
        .createInvitation(widget.groupId, inviteeId: profile.id);
    if (!mounted || invitation == null) return;
    ref.invalidate(groupInvitationsProvider(widget.groupId));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${profile.username} was invited.')));
  }

  Future<void> _cancel(GroupInvitationModel invitation) async {
    final success = await ref
        .read(invitationControllerProvider.notifier)
        .cancelInvitation(invitation.id);
    if (success) {
      ref.invalidate(groupInvitationsProvider(widget.groupId));
      if (_latestCode == invitation.code && mounted) {
        setState(() => _latestCode = null);
      }
    }
  }
}

class _CodeCard extends StatelessWidget {
  const _CodeCard({required this.code, required this.groupName});

  final String code;
  final String groupName;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            SelectableText(
              code,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                letterSpacing: 4,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(
                    text:
                        'Join my SplitShare group “$groupName” with code $code',
                  ),
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Invite copied.')),
                  );
                }
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copy invite'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchResults extends ConsumerWidget {
  const _SearchResults({
    required this.detail,
    required this.query,
    required this.busy,
    required this.onInvite,
  });

  final GroupDetailModel detail;
  final String query;
  final bool busy;
  final ValueChanged<ProfileModel> onInvite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (query.length < 2) {
      return const Text('Enter at least two characters to search.');
    }
    final results = ref.watch(userSearchProvider(query));
    final memberIds = detail.members.map((member) => member.profile.id).toSet();
    return results.when(
      loading: () => const LinearProgressIndicator(),
      error: (error, stackTrace) =>
          const Text('Search could not be completed.'),
      data: (profiles) {
        final available = profiles
            .where((profile) => !memberIds.contains(profile.id))
            .toList(growable: false);
        if (available.isEmpty) return const Text('No matching users found.');
        return Card(
          child: Column(
            children: available
                .map(
                  (profile) => ListTile(
                    leading: CircleAvatar(
                      child: Text(
                        _initials(profile.fullName ?? profile.username),
                      ),
                    ),
                    title: Text(profile.fullName ?? profile.username),
                    subtitle: Text('@${profile.username}'),
                    trailing: TextButton(
                      onPressed: busy ? null : () => onInvite(profile),
                      child: const Text('Invite'),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
        );
      },
    );
  }
}

String _date(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

String _initials(String name) => name
    .split(RegExp(r'\s+'))
    .where((part) => part.isNotEmpty)
    .take(2)
    .map((part) => part[0].toUpperCase())
    .join();

String _errorMessage(Object error) {
  if (error is PostgrestException) return error.message;
  return 'The invitation could not be created. Try again.';
}
