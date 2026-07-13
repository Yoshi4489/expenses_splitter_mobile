import 'package:expenses_splitter/core/widgets/default_app_bar.dart';
import 'package:expenses_splitter/features/auth/application/auth_controller.dart';
import 'package:expenses_splitter/features/auth/data/profile_repository.dart';
import 'package:expenses_splitter/features/auth/presentation/auth_error_message.dart';
import 'package:expenses_splitter/features/dashboard/widgets/balance_summary_card.dart';
import 'package:expenses_splitter/features/dashboard/widgets/to_pay_summary_card.dart';
import 'package:expenses_splitter/features/dashboard/widgets/to_receive_summary_card.dart';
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

    return Scaffold(
      appBar: DefaultAppBar(
        showBackButton: false,
        actions: [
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
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              profile.when(
                data: (value) => Text(
                  value?.fullName == null
                      ? 'Welcome back'
                      : 'Welcome, ${value!.fullName}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                loading: () => const SizedBox(height: 28),
                error: (error, stackTrace) => Text(
                  'Welcome back',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 16),
              const BalanceSummaryCard(),
              const SizedBox(height: 16),
              const Expanded(child: ToReceiveSummaryCard()),
              const SizedBox(height: 16),
              const Expanded(child: ToPaySummaryCard()),
            ],
          ),
        ),
      ),
    );
  }
}
