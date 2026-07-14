import 'package:expenses_splitter/core/widgets/default_app_bar.dart';
import 'package:expenses_splitter/features/dashboard/application/dashboard_summary_provider.dart';
import 'package:expenses_splitter/features/groups/application/group_management_controller.dart';
import 'package:expenses_splitter/features/groups/data/group_detail_model.dart';
import 'package:expenses_splitter/features/groups/data/group_model.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GroupSettingsScreen extends ConsumerStatefulWidget {
  const GroupSettingsScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<GroupSettingsScreen> createState() =>
      _GroupSettingsScreenState();
}

class _GroupSettingsScreenState extends ConsumerState<GroupSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _currencyController = TextEditingController();
  String? _initializedGroupId;
  GroupCategory _category = GroupCategory.other;
  bool _simplifyDebts = true;

  @override
  void dispose() {
    _nameController.dispose();
    _currencyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(groupManagementControllerProvider, (previous, next) {
      if (next case AsyncError(:final error)) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_errorMessage(error))));
      }
    });
    final detail = ref.watch(groupDetailProvider(widget.groupId));

    return Scaffold(
      appBar: const DefaultAppBar(title: 'Group Settings'),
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
          data: _buildSettings,
        ),
      ),
    );
  }

  Widget _buildSettings(GroupDetailModel detail) {
    if (_initializedGroupId != detail.group.id) {
      _nameController.text = detail.group.name;
      _currencyController.text = detail.group.currencyCode;
      _category = detail.group.category;
      _simplifyDebts = detail.group.simplifyDebts;
      _initializedGroupId = detail.group.id;
    }
    final currentMembership = detail.members.firstWhere(
      (member) => member.profile.id == detail.currentUserId,
    );
    final isOwner = currentMembership.role == 'owner';
    final actionState = ref.watch(groupManagementControllerProvider);
    final busy = actionState.isLoading;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      children: [
        if (isOwner) ...[
          Text('Group details', style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      key: const Key('settingsGroupName'),
                      controller: _nameController,
                      maxLength: 100,
                      decoration: const InputDecoration(
                        labelText: 'Group name',
                        prefixIcon: Icon(Icons.edit_outlined),
                      ),
                      validator: (value) => (value?.trim().isEmpty ?? true)
                          ? 'Enter a group name.'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<GroupCategory>(
                      initialValue: _category,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: GroupCategory.values
                          .map(
                            (category) => DropdownMenuItem(
                              value: category,
                              child: Text(category.label),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: busy
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() => _category = value);
                              }
                            },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _currencyController,
                      maxLength: 3,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Default currency',
                        prefixIcon: Icon(Icons.payments_outlined),
                      ),
                      validator: (value) =>
                          RegExp(r'^[A-Za-z]{3}$').hasMatch(value?.trim() ?? '')
                          ? null
                          : 'Use a three-letter currency code.',
                    ),
                    const SizedBox(height: 4),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _simplifyDebts,
                      title: const Text('Simplify debts'),
                      subtitle: const Text(
                        'Reduce the number of suggested payments.',
                      ),
                      onChanged: busy
                          ? null
                          : (value) => setState(() => _simplifyDebts = value),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('saveGroupSettings'),
                        onPressed: busy ? null : () => _saveSettings(detail),
                        icon: const Icon(Icons.save_outlined),
                        label: const Text('Save changes'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
        Row(
          children: [
            Expanded(child: Text('Members', style: theme.textTheme.titleLarge)),
            if (isOwner)
              IconButton(
                tooltip: 'Invite people',
                onPressed: busy
                    ? null
                    : () => context.pushNamed(
                        'invite-group',
                        pathParameters: {'groupId': detail.group.id},
                      ),
                icon: const Icon(Icons.link),
              ),
            if (isOwner)
              TextButton.icon(
                onPressed: busy ? null : () => _showAddMembers(detail),
                icon: const Icon(Icons.person_add_outlined),
                label: const Text('Add'),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: detail.members
                .map((member) {
                  final profile = member.profile;
                  final name = profile.fullName ?? profile.username;
                  final isCurrentUser = profile.id == detail.currentUserId;
                  return ListTile(
                    leading: CircleAvatar(
                      foregroundImage: profile.avatarUrl == null
                          ? null
                          : NetworkImage(profile.avatarUrl!),
                      child: Text(_initials(name)),
                    ),
                    title: Text(isCurrentUser ? '$name (You)' : name),
                    subtitle: Text(member.role == 'owner' ? 'Owner' : 'Member'),
                    trailing: isOwner && !isCurrentUser
                        ? PopupMenuButton<_MemberAction>(
                            enabled: !busy,
                            onSelected: (action) {
                              if (action == _MemberAction.transfer) {
                                _confirmTransfer(detail, member);
                              } else {
                                _confirmRemove(detail, member);
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: _MemberAction.transfer,
                                child: Text('Make owner'),
                              ),
                              PopupMenuItem(
                                value: _MemberAction.remove,
                                child: Text('Remove member'),
                              ),
                            ],
                          )
                        : member.role == 'owner'
                        ? const Icon(Icons.workspace_premium_outlined)
                        : null,
                  );
                })
                .toList(growable: false),
          ),
        ),
        const SizedBox(height: 26),
        Text('Danger zone', style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        Card(
          child: isOwner
              ? ListTile(
                  leading: Icon(
                    Icons.delete_forever_outlined,
                    color: theme.colorScheme.error,
                  ),
                  title: const Text('Delete group'),
                  subtitle: const Text(
                    'Permanently delete expenses, payments, and memberships.',
                  ),
                  onTap: busy ? null : () => _confirmDelete(detail),
                )
              : ListTile(
                  leading: Icon(
                    Icons.exit_to_app,
                    color: theme.colorScheme.error,
                  ),
                  title: const Text('Leave group'),
                  subtitle: const Text(
                    'You can leave if you have no expense or payment history.',
                  ),
                  onTap: busy ? null : () => _confirmLeave(detail),
                ),
        ),
      ],
    );
  }

  Future<void> _saveSettings(GroupDetailModel detail) async {
    if (!_formKey.currentState!.validate()) return;
    final success = await ref
        .read(groupManagementControllerProvider.notifier)
        .updateGroup(
          groupId: detail.group.id,
          name: _nameController.text.trim(),
          category: _category,
          currencyCode: _currencyController.text.trim().toUpperCase(),
          simplifyDebts: _simplifyDebts,
        );
    if (!success || !mounted) return;
    _refreshGroup();
    _showMessage('Group settings updated.');
  }

  Future<void> _showAddMembers(GroupDetailModel detail) async {
    final profiles = await ref.read(availableGroupMembersProvider.future);
    if (!mounted) return;
    final existingIds = detail.members
        .map((member) => member.profile.id)
        .toSet();
    final available = profiles
        .where((profile) => !existingIds.contains(profile.id))
        .toList(growable: false);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Add a member',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              if (available.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text('No additional profiles are available.'),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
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
                            onTap: () async {
                              Navigator.pop(sheetContext);
                              final success = await ref
                                  .read(
                                    groupManagementControllerProvider.notifier,
                                  )
                                  .addMember(detail.group.id, profile.id);
                              if (!success || !mounted) return;
                              _refreshGroup();
                              _showMessage('Member added.');
                            },
                          ),
                        )
                        .toList(growable: false),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmRemove(
    GroupDetailModel detail,
    GroupMemberModel member,
  ) async {
    final name = member.profile.fullName ?? member.profile.username;
    if (!await _confirm(
      'Remove $name?',
      'They will lose access to this group.',
    )) {
      return;
    }
    final success = await ref
        .read(groupManagementControllerProvider.notifier)
        .removeMember(detail.group.id, member.profile.id);
    if (!success || !mounted) return;
    _refreshGroup();
    _showMessage('$name was removed.');
  }

  Future<void> _confirmTransfer(
    GroupDetailModel detail,
    GroupMemberModel member,
  ) async {
    final name = member.profile.fullName ?? member.profile.username;
    if (!await _confirm(
      'Make $name the owner?',
      'You will become a regular member and lose owner controls.',
    )) {
      return;
    }
    final success = await ref
        .read(groupManagementControllerProvider.notifier)
        .transferOwnership(detail.group.id, member.profile.id);
    if (!success || !mounted) return;
    _refreshGroup();
    _showMessage('Ownership transferred to $name.');
  }

  Future<void> _confirmLeave(GroupDetailModel detail) async {
    if (!await _confirm(
      'Leave ${detail.group.name}?',
      'You will lose access to this group.',
    )) {
      return;
    }
    final success = await ref
        .read(groupManagementControllerProvider.notifier)
        .leaveGroup(detail.group.id);
    if (!success || !mounted) return;
    _refreshAll();
    context.goNamed('groups');
  }

  Future<void> _confirmDelete(GroupDetailModel detail) async {
    if (!await _confirm(
      'Delete ${detail.group.name}?',
      'This permanently deletes all group expenses and payments.',
    )) {
      return;
    }
    final success = await ref
        .read(groupManagementControllerProvider.notifier)
        .deleteGroup(detail.group.id);
    if (!success || !mounted) return;
    _refreshAll();
    context.goNamed('groups');
  }

  Future<bool> _confirm(String title, String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Continue'),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _refreshGroup() {
    ref.invalidate(groupDetailProvider(widget.groupId));
    ref.invalidate(groupSummariesProvider);
    ref.invalidate(dashboardSummaryProvider);
  }

  void _refreshAll() {
    ref.invalidate(groupSummariesProvider);
    ref.invalidate(dashboardSummaryProvider);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

enum _MemberAction { transfer, remove }

String _initials(String name) => name
    .split(RegExp(r'\s+'))
    .where((part) => part.isNotEmpty)
    .take(2)
    .map((part) => part[0].toUpperCase())
    .join();

String _errorMessage(Object error) {
  if (error is PostgrestException) return error.message;
  return 'The group could not be changed. Try again.';
}
