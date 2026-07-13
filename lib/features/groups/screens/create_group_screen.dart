import 'package:expenses_splitter/core/widgets/default_app_bar.dart';
import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/groups/application/group_creation_controller.dart';
import 'package:expenses_splitter/features/groups/data/group_model.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CreateGroupScreen extends ConsumerStatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  ConsumerState<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends ConsumerState<CreateGroupScreen> {
  final _nameFormKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _pageController = PageController();
  int _step = 0;
  String _memberSearch = '';

  @override
  void dispose() {
    _nameController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _goToStep(int step) {
    setState(() => _step = step);
    _pageController.animateToPage(
      step,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  void _goBack() {
    if (_step == 0) {
      context.pop();
      return;
    }
    _goToStep(_step - 1);
  }

  Future<void> _continue() async {
    final controller = ref.read(groupCreationControllerProvider.notifier);

    if (_step == 0) {
      if (!_nameFormKey.currentState!.validate()) return;
      controller.setDetails(
        name: _nameController.text,
        category: ref.read(groupCreationControllerProvider).category,
      );
      _goToStep(1);
      return;
    }

    if (_step == 1) {
      _goToStep(2);
      return;
    }

    final group = await controller.createGroup();
    if (!mounted || group == null) return;

    controller.reset();
    context.goNamed('group-detail', pathParameters: {'groupId': group.id});
  }

  String _errorMessage(Object error) {
    if (error is PostgrestException) return error.message;
    return 'The group could not be created. Try again.';
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(groupCreationControllerProvider, (previous, next) {
      if (next.submission case AsyncError(:final error)) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_errorMessage(error))));
      }
    });

    final state = ref.watch(groupCreationControllerProvider);
    final isSubmitting = state.submission.isLoading;

    return Scaffold(
      appBar: DefaultAppBar(
        title: _step == 2 ? 'Final Touches' : 'Create Group',
        showBackButton: false,
        leading: IconButton(
          tooltip: _step == 0 ? 'Close' : 'Back',
          onPressed: isSubmitting ? null : _goBack,
          icon: Icon(_step == 0 ? Icons.close : Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            _StepProgress(currentStep: _step),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildDetailsStep(state),
                  _buildMembersStep(state),
                  _buildReviewStep(state),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: FilledButton.icon(
            key: const Key('groupContinue'),
            onPressed: isSubmitting ? null : _continue,
            icon: isSubmitting
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    _step == 2
                        ? Icons.check_circle_outline
                        : Icons.arrow_forward,
                  ),
            label: Text(
              isSubmitting
                  ? 'Creating group…'
                  : _step == 2
                  ? 'Create Group'
                  : 'Continue',
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailsStep(GroupCreationState state) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _nameFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text("What's the occasion?", style: theme.textTheme.headlineMedium),
            const SizedBox(height: 20),
            TextFormField(
              key: const Key('groupName'),
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'Group name',
                hintText: 'e.g. Ski Trip 2026',
                prefixIcon: Icon(Icons.edit_outlined),
              ),
              validator: (value) {
                final name = value?.trim() ?? '';
                if (name.isEmpty) return 'Enter a group name.';
                return null;
              },
              onFieldSubmitted: (_) => _continue(),
            ),
            const SizedBox(height: 20),
            Text(
              'SELECT CATEGORY',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.35,
              children: GroupCategory.values
                  .map((category) {
                    final selected = category == state.category;
                    return _CategoryCard(
                      key: Key('category_${category.databaseValue}'),
                      category: category,
                      selected: selected,
                      onTap: () => ref
                          .read(groupCreationControllerProvider.notifier)
                          .setDetails(
                            name: _nameController.text,
                            category: category,
                          ),
                    );
                  })
                  .toList(growable: false),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMembersStep(GroupCreationState state) {
    final profiles = ref.watch(availableGroupMembersProvider);
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Add Members', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 16),
          TextField(
            decoration: const InputDecoration(
              hintText: 'Search people…',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) => setState(() {
              _memberSearch = value.trim().toLowerCase();
            }),
          ),
          if (state.selectedMembers.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'Selected (${state.selectedMembers.length})',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: state.selectedMembers
                  .map((profile) {
                    return InputChip(
                      avatar: _ProfileAvatar(profile: profile, radius: 14),
                      label: Text(profile.fullName ?? profile.username),
                      onDeleted: () => ref
                          .read(groupCreationControllerProvider.notifier)
                          .toggleMember(profile),
                    );
                  })
                  .toList(growable: false),
            ),
          ],
          const SizedBox(height: 24),
          Text('Suggested people', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          profiles.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, stackTrace) => Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Text('People could not be loaded.'),
                    TextButton.icon(
                      onPressed: () =>
                          ref.invalidate(availableGroupMembersProvider),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            ),
            data: (items) {
              final filtered = items
                  .where((profile) {
                    if (_memberSearch.isEmpty) return true;
                    return (profile.fullName ?? '').toLowerCase().contains(
                          _memberSearch,
                        ) ||
                        profile.username.toLowerCase().contains(_memberSearch);
                  })
                  .toList(growable: false);

              if (filtered.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('No people found yet.')),
                );
              }

              return Card(
                child: Column(
                  children: filtered
                      .map((profile) {
                        final selected = state.selectedMembers.any(
                          (member) => member.id == profile.id,
                        );
                        return ListTile(
                          leading: _ProfileAvatar(profile: profile),
                          title: Text(profile.fullName ?? profile.username),
                          subtitle: Text('@${profile.username}'),
                          trailing: selected
                              ? const Icon(Icons.check_circle)
                              : const Icon(Icons.add_circle_outline),
                          onTap: () => ref
                              .read(groupCreationControllerProvider.notifier)
                              .toggleMember(profile),
                        );
                      })
                      .toList(growable: false),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReviewStep(GroupCreationState state) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _CategoryIcon(category: state.category),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(state.name, style: theme.textTheme.titleLarge),
                            Text('${state.category.label} category'),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  Text(
                    'Members (${state.selectedMembers.length + 1})',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    children: [
                      const Chip(
                        avatar: CircleAvatar(
                          child: Icon(Icons.person, size: 16),
                        ),
                        label: Text('You'),
                      ),
                      ...state.selectedMembers.map(
                        (profile) => Chip(
                          avatar: _ProfileAvatar(profile: profile, radius: 14),
                          label: Text(profile.fullName ?? profile.username),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          DropdownButtonFormField<String>(
            initialValue: state.currencyCode,
            decoration: const InputDecoration(
              labelText: 'Default currency',
              prefixIcon: Icon(Icons.payments_outlined),
            ),
            items: const [
              DropdownMenuItem(
                value: 'USD',
                child: Text('USD (\$) — US Dollar'),
              ),
              DropdownMenuItem(value: 'EUR', child: Text('EUR (€) — Euro')),
              DropdownMenuItem(
                value: 'GBP',
                child: Text('GBP (£) — British Pound'),
              ),
              DropdownMenuItem(
                value: 'CAD',
                child: Text('CAD (\$) — Canadian Dollar'),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                ref
                    .read(groupCreationControllerProvider.notifier)
                    .setCurrency(value);
              }
            },
          ),
          const SizedBox(height: 16),
          Card(
            child: SwitchListTile(
              value: state.simplifyDebts,
              title: const Text('Simplify Debts'),
              subtitle: const Text(
                'Minimize the total number of transactions between members.',
              ),
              onChanged: ref
                  .read(groupCreationControllerProvider.notifier)
                  .setSimplifyDebts,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepProgress extends StatelessWidget {
  const _StepProgress({required this.currentStep});

  final int currentStep;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Column(
        children: [
          Text(
            'Step ${currentStep + 1} of 3',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 10),
          Row(
            children: List.generate(3, (index) {
              return Expanded(
                child: Container(
                  height: 4,
                  margin: EdgeInsets.only(right: index == 2 ? 0 : 8),
                  decoration: BoxDecoration(
                    color: index <= currentStep
                        ? colors.primary
                        : colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    super.key,
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final GroupCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: selected ? colors.primary.withValues(alpha: 0.12) : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? colors.primary : colors.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _CategoryIcon(category: category),
            const SizedBox(height: 8),
            Text(
              category.label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryIcon extends StatelessWidget {
  const _CategoryIcon({required this.category});

  final GroupCategory category;

  IconData get _icon => switch (category) {
    GroupCategory.trip => Icons.flight_takeoff,
    GroupCategory.home => Icons.home_outlined,
    GroupCategory.couple => Icons.favorite_outline,
    GroupCategory.other => Icons.more_horiz,
  };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return CircleAvatar(
      radius: 24,
      backgroundColor: colors.primary.withValues(alpha: 0.14),
      foregroundColor: colors.primary,
      child: Icon(_icon),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.profile, this.radius = 20});

  final ProfileModel profile;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final displayName = profile.fullName ?? profile.username;
    final initials = displayName
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return CircleAvatar(
      radius: radius,
      foregroundImage: profile.avatarUrl == null
          ? null
          : NetworkImage(profile.avatarUrl!),
      child: Text(initials),
    );
  }
}
