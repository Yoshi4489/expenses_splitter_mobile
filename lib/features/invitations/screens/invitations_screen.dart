import 'dart:async';

import 'package:expenses_splitter/core/widgets/default_app_bar.dart';
import 'package:expenses_splitter/core/widgets/main_navigation_bar.dart';
import 'package:expenses_splitter/features/dashboard/application/dashboard_summary_provider.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:expenses_splitter/features/invitations/application/invitation_controller.dart';
import 'package:expenses_splitter/features/invitations/data/invitation_model.dart';
import 'package:expenses_splitter/features/invitations/data/invitation_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class InvitationsScreen extends ConsumerWidget {
  const InvitationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(invitationControllerProvider, (previous, next) {
      if (next case AsyncError(:final error)) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_errorMessage(error))));
      }
    });
    final invitations = ref.watch(pendingInvitationsProvider);
    final action = ref.watch(invitationControllerProvider);

    return Scaffold(
      appBar: const DefaultAppBar(title: 'Invitations', showBackButton: false),
      bottomNavigationBar: const MainNavigationBar(
        selected: MainDestination.invitations,
      ),
      body: SafeArea(
        top: false,
        child: invitations.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => _InvitationLoadError(
            message: _loadErrorMessage(error),
            onRetry: () => ref.invalidate(pendingInvitationsProvider),
          ),
          data: (items) => RefreshIndicator(
            onRefresh: () => ref.refresh(pendingInvitationsProvider.future),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => context.pushNamed('join-group'),
                  icon: const Icon(Icons.key_outlined),
                  label: const Text('Join a group with a code'),
                ),
                const SizedBox(height: 18),
                if (items.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: Column(
                        children: [
                          Icon(Icons.mark_email_read_outlined, size: 48),
                          SizedBox(height: 12),
                          Text('No pending invitations'),
                          SizedBox(height: 4),
                          Text(
                            'New group invitations will appear here.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...items.map(
                    (invitation) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _InvitationCard(
                        invitation: invitation,
                        busy: action.isLoading,
                        onAccept: () => _accept(context, ref, invitation),
                        onDecline: () => _decline(ref, invitation),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _accept(
    BuildContext context,
    WidgetRef ref,
    GroupInvitationModel invitation,
  ) async {
    final group = await ref
        .read(invitationControllerProvider.notifier)
        .acceptInvitation(invitation.code);
    if (group == null || !context.mounted) return;
    ref.invalidate(pendingInvitationsProvider);
    ref.invalidate(groupSummariesProvider);
    ref.invalidate(dashboardSummaryProvider);
    context.goNamed('group-detail', pathParameters: {'groupId': group.id});
  }

  Future<void> _decline(WidgetRef ref, GroupInvitationModel invitation) async {
    final success = await ref
        .read(invitationControllerProvider.notifier)
        .declineInvitation(invitation.id);
    if (success) ref.invalidate(pendingInvitationsProvider);
  }
}

class _InvitationLoadError extends StatelessWidget {
  const _InvitationLoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _InvitationCard extends StatelessWidget {
  const _InvitationCard({
    required this.invitation,
    required this.busy,
    required this.onAccept,
    required this.onDecline,
  });

  final GroupInvitationModel invitation;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final inviter =
        invitation.invitedBy.fullName ?? invitation.invitedBy.username;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              invitation.group.name,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text('$inviter invited you to join this group.'),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: busy ? null : onDecline,
                  child: const Text('Decline'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: busy ? null : onAccept,
                  child: const Text('Accept'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _errorMessage(Object error) {
  if (error is PostgrestException) return error.message;
  return 'The invitation could not be updated. Try again.';
}

String _loadErrorMessage(Object error) {
  if (error is TimeoutException) {
    return 'Invitations took too long to load. Check your connection and try again.';
  }
  if (error is PostgrestException) return error.message;
  return 'Invitations could not be loaded. Please try again.';
}
