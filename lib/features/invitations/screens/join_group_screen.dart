import 'package:expenses_splitter/core/widgets/default_app_bar.dart';
import 'package:expenses_splitter/features/dashboard/application/dashboard_summary_provider.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:expenses_splitter/features/invitations/application/invitation_controller.dart';
import 'package:expenses_splitter/features/invitations/data/invitation_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class JoinGroupScreen extends ConsumerStatefulWidget {
  const JoinGroupScreen({super.key});

  @override
  ConsumerState<JoinGroupScreen> createState() => _JoinGroupScreenState();
}

class _JoinGroupScreenState extends ConsumerState<JoinGroupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(invitationControllerProvider, (previous, next) {
      if (next case AsyncError(:final error)) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_errorMessage(error))));
      }
    });
    final state = ref.watch(invitationControllerProvider);

    return Scaffold(
      appBar: const DefaultAppBar(title: 'Join a Group'),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.group_add_outlined, size: 64),
                const SizedBox(height: 20),
                Text(
                  'Enter your invite code',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Ask the group owner for their free eight-character code.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                TextFormField(
                  key: const Key('inviteCode'),
                  controller: _codeController,
                  textCapitalization: TextCapitalization.characters,
                  textAlign: TextAlign.center,
                  maxLength: 8,
                  decoration: const InputDecoration(
                    labelText: 'Invite code',
                    hintText: 'AB12CD34',
                  ),
                  validator: (value) =>
                      RegExp(r'^[A-Za-z0-9]{8}$').hasMatch(value?.trim() ?? '')
                      ? null
                      : 'Enter an eight-character invite code.',
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  key: const Key('joinGroup'),
                  onPressed: state.isLoading ? null : _join,
                  icon: state.isLoading
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.login),
                  label: Text(state.isLoading ? 'Joining…' : 'Join Group'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _join() async {
    if (!_formKey.currentState!.validate()) return;
    final group = await ref
        .read(invitationControllerProvider.notifier)
        .acceptInvitation(_codeController.text);
    if (!mounted || group == null) return;
    ref.invalidate(pendingInvitationsProvider);
    ref.invalidate(groupSummariesProvider);
    ref.invalidate(dashboardSummaryProvider);
    context.goNamed('group-detail', pathParameters: {'groupId': group.id});
  }
}

String _errorMessage(Object error) {
  if (error is PostgrestException) return error.message;
  return 'The group could not be joined. Check the code and try again.';
}
