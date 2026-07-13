import 'package:expenses_splitter/core/widgets/default_app_bar.dart';
import 'package:expenses_splitter/features/groups/data/group_detail_model.dart';
import 'package:expenses_splitter/features/groups/data/group_model.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class MyGroupsScreen extends ConsumerWidget {
  const MyGroupsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaries = ref.watch(groupSummariesProvider);

    return Scaffold(
      appBar: DefaultAppBar(
        title: 'Your Groups',
        actions: [
          IconButton(
            tooltip: 'Home',
            onPressed: () => context.goNamed('dashboard'),
            icon: const Icon(Icons.home_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Create group',
        onPressed: () => context.pushNamed('create-group'),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        top: false,
        child: summaries.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => _GroupsError(
            onRetry: () => ref.invalidate(groupSummariesProvider),
          ),
          data: (items) => _GroupsContent(
            items: items,
            onRefresh: () => ref.refresh(groupSummariesProvider.future),
          ),
        ),
      ),
    );
  }
}

class _GroupsContent extends StatelessWidget {
  const _GroupsContent({required this.items, required this.onRefresh});

  final List<GroupSummaryModel> items;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalBalance = items.fold<double>(
      0,
      (total, summary) => total + summary.currentUserBalance,
    );

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your Groups', style: theme.textTheme.headlineMedium),
                    const SizedBox(height: 4),
                    Text(
                      'Manage shared expenses with friends.',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Total balance', style: theme.textTheme.labelMedium),
                  const SizedBox(height: 4),
                  Text(
                    _signedAmount(totalBalance),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: _balanceColor(context, totalBalance),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (items.isEmpty)
            _EmptyGroups(onCreate: () => context.pushNamed('create-group'))
          else
            ...items.map(
              (summary) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _GroupCard(summary: summary),
              ),
            ),
        ],
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.summary});

  final GroupSummaryModel summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final balance = summary.currentUserBalance;
    final balanceLabel = balance > 0.005
        ? 'You are owed'
        : balance < -0.005
        ? 'You owe'
        : 'All settled up';

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.pushNamed(
          'group-detail',
          pathParameters: {'groupId': summary.group.id},
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _GroupCategoryIcon(category: summary.group.category),
                  const Spacer(),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 18),
              Text(summary.group.name, style: theme.textTheme.titleLarge),
              const SizedBox(height: 2),
              Text(
                '${summary.memberCount} ${summary.memberCount == 1 ? 'member' : 'members'}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const Divider(height: 28),
              Row(
                children: [
                  Text(balanceLabel),
                  const Spacer(),
                  if (balance.abs() > 0.005)
                    Text(
                      '${summary.group.currencyCode} ${balance.abs().toStringAsFixed(2)}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: _balanceColor(context, balance),
                        fontWeight: FontWeight.w700,
                      ),
                    )
                  else
                    Icon(
                      Icons.check_circle_outline,
                      color: theme.colorScheme.primary,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyGroups extends StatelessWidget {
  const _EmptyGroups({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            const Icon(Icons.groups_outlined, size: 52),
            const SizedBox(height: 12),
            Text(
              'No groups yet',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            const Text(
              'Create your first group to start splitting expenses.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: const Text('Create Group'),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupsError extends StatelessWidget {
  const _GroupsError({required this.onRetry});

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
            const Text('Your groups could not be loaded.'),
            const SizedBox(height: 12),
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

class _GroupCategoryIcon extends StatelessWidget {
  const _GroupCategoryIcon({required this.category});

  final GroupCategory category;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final icon = switch (category) {
      GroupCategory.trip => Icons.flight_takeoff,
      GroupCategory.home => Icons.home_outlined,
      GroupCategory.couple => Icons.favorite_outline,
      GroupCategory.other => Icons.more_horiz,
    };

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: colors.primary),
    );
  }
}

Color _balanceColor(BuildContext context, double balance) {
  final colors = Theme.of(context).colorScheme;
  if (balance > 0.005) return colors.primary;
  if (balance < -0.005) return colors.error;
  return colors.onSurfaceVariant;
}

String _signedAmount(double amount) {
  if (amount > 0.005) return '+${amount.toStringAsFixed(2)}';
  if (amount < -0.005) return '-${amount.abs().toStringAsFixed(2)}';
  return '0.00';
}
