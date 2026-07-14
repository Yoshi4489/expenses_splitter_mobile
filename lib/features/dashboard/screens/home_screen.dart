import 'package:expenses_splitter/core/widgets/default_app_bar.dart';
import 'package:expenses_splitter/features/auth/application/auth_controller.dart';
import 'package:expenses_splitter/features/auth/data/profile_repository.dart';
import 'package:expenses_splitter/features/auth/presentation/auth_error_message.dart';
import 'package:expenses_splitter/features/dashboard/application/dashboard_summary_provider.dart';
import 'package:expenses_splitter/features/dashboard/data/dashboard_summary_model.dart';
import 'package:expenses_splitter/features/dashboard/widgets/balance_summary_card.dart';
import 'package:expenses_splitter/features/dashboard/widgets/recent_activity_card.dart';
import 'package:expenses_splitter/features/dashboard/widgets/to_pay_summary_card.dart';
import 'package:expenses_splitter/features/dashboard/widgets/to_receive_summary_card.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(authControllerProvider, (previous, next) {
      if (next case AsyncError(:final error)) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(authErrorMessage(error))));
      }
    });

    final profile = ref.watch(currentProfileProvider);
    final authState = ref.watch(authControllerProvider);
    final dashboard = ref.watch(dashboardSummaryProvider);

    return Scaffold(
      appBar: DefaultAppBar(
        showBackButton: false,
        actions: [
          IconButton(
            tooltip: 'Your account',
            onPressed: () => context.pushNamed('account'),
            icon: const Icon(Icons.account_circle_outlined),
          ),
          IconButton(
            tooltip: 'Invitations',
            onPressed: () => context.pushNamed('invitations'),
            icon: const Icon(Icons.mail_outline),
          ),
          IconButton(
            tooltip: 'Your groups',
            onPressed: () => context.pushNamed('groups'),
            icon: const Icon(Icons.groups_outlined),
          ),
          IconButton(
            tooltip: 'Log out',
            onPressed: authState.isLoading
                ? null
                : () => ref.read(authControllerProvider.notifier).signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.pushNamed('create-group'),
        icon: const Icon(Icons.group_add_outlined),
        label: const Text('Create group'),
      ),
      body: SafeArea(
        top: false,
        child: dashboard.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) =>
              _DashboardError(onRetry: () => _refresh(ref)),
          data: (summary) => _DashboardContent(
            summary: summary,
            welcomeName: switch (profile) {
              AsyncData(:final value) => value?.fullName,
              _ => null,
            },
            onRefresh: () => _refresh(ref),
          ),
        ),
      ),
    );
  }

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(groupSummariesProvider);
    final _ = await ref.refresh(dashboardSummaryProvider.future);
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.summary,
    required this.welcomeName,
    required this.onRefresh,
  });

  final DashboardSummaryModel summary;
  final String? welcomeName;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
        children: [
          Text(
            welcomeName == null ? 'Welcome back' : 'Welcome, $welcomeName',
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            summary.groups.isEmpty
                ? 'Create your first group to get started.'
                : '${summary.groups.length} active '
                      '${summary.groups.length == 1 ? 'group' : 'groups'}',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          BalanceSummaryCard(balances: summary.currencyBalances),
          const SizedBox(height: 14),
          ToReceiveSummaryCard(
            groups: summary.groupsOwingUser,
            onGroupTap: (groupId) => context.pushNamed(
              'group-detail',
              pathParameters: {'groupId': groupId},
            ),
          ),
          const SizedBox(height: 14),
          ToPaySummaryCard(
            groups: summary.groupsUserOwes,
            onGroupTap: (groupId) => context.pushNamed(
              'group-detail',
              pathParameters: {'groupId': groupId},
            ),
          ),
          const SizedBox(height: 14),
          RecentActivityCard(
            items: summary.recentActivity,
            onExpenseTap: (groupId, expenseId) => context.pushNamed(
              'expense-detail',
              pathParameters: {'groupId': groupId, 'expenseId': expenseId},
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.onRetry});

  final Future<void> Function() onRetry;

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
            const Text('Your dashboard could not be loaded.'),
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
