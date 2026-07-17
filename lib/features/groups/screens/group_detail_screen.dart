import 'package:expenses_splitter/core/widgets/default_app_bar.dart';
import 'package:expenses_splitter/core/widgets/main_navigation_bar.dart';
import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/groups/data/group_detail_model.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:expenses_splitter/features/settlements/domain/settlement_simplifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class GroupDetailScreen extends ConsumerStatefulWidget {
  const GroupDetailScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends ConsumerState<GroupDetailScreen> {
  String? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(groupDetailProvider(widget.groupId));
    final title = switch (detail) {
      AsyncData(:final value) => value.group.name,
      _ => 'Group details',
    };

    return Scaffold(
      appBar: DefaultAppBar(
        title: title,
        actions: detail is AsyncData<GroupDetailModel>
            ? [
                IconButton(
                  tooltip: 'Group settings',
                  onPressed: () => context.pushNamed(
                    'group-settings',
                    pathParameters: {'groupId': widget.groupId},
                  ),
                  icon: const Icon(Icons.settings_outlined),
                ),
              ]
            : null,
      ),
      bottomNavigationBar: const MainNavigationBar(
        selected: MainDestination.groups,
      ),
      floatingActionButton: detail is AsyncData<GroupDetailModel>
          ? FloatingActionButton.extended(
              key: const Key('addExpense'),
              onPressed: () => context.pushNamed(
                'add-expense',
                pathParameters: {'groupId': widget.groupId},
              ),
              icon: const Icon(Icons.add),
              label: const Text('Add expense'),
            )
          : null,
      body: SafeArea(
        top: false,
        child: detail.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => _DetailError(
            onRetry: () => ref.invalidate(groupDetailProvider(widget.groupId)),
          ),
          data: _buildDetail,
        ),
      ),
    );
  }

  Widget _buildDetail(GroupDetailModel detail) {
    final theme = Theme.of(context);
    final categories = detail.expenses
        .map((expense) => expense.category)
        .toSet()
        .toList(growable: false);
    final expenses = _selectedCategory == null
        ? detail.expenses
        : detail.expenses
              .where((expense) => expense.category == _selectedCategory)
              .toList(growable: false);

    final owingMembers = detail.memberBalances
        .where(
          (balance) =>
              balance.member.profile.id != detail.currentUserId &&
              balance.amount < -0.005,
        )
        .toList(growable: false);
    final owedMembers = detail.memberBalances
        .where(
          (balance) =>
              balance.member.profile.id != detail.currentUserId &&
              balance.amount > 0.005,
        )
        .toList(growable: false);
    final balancesByUser = {
      for (final balance in detail.memberBalances)
        balance.member.profile.id: balance.amount,
    };
    final settlementSuggestions = simplifySettlements(balancesByUser);
    final membersById = {
      for (final member in detail.members) member.profile.id: member,
    };
    final currentMembership = membersById[detail.currentUserId];
    final canRecordForOthers =
        currentMembership?.role == 'owner' ||
        currentMembership?.role == 'admin';

    return RefreshIndicator(
      onRefresh: () => ref.refresh(groupDetailProvider(widget.groupId).future),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
        children: [
          Center(
            child: Wrap(
              spacing: -8,
              children: detail.members
                  .take(5)
                  .map(
                    (member) => Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: _MemberAvatar(profile: member.profile, radius: 25),
                    ),
                  )
                  .toList(growable: false),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _balanceMessage(detail.currentUserBalance),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: _balanceColor(context, detail.currentUserBalance),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          _MemberBalanceCard(
            title: 'Who owes you',
            amount: detail.currentUserBalance > 0
                ? detail.currentUserBalance
                : 0,
            currencyCode: detail.group.currencyCode,
            members: owingMembers,
            positive: true,
          ),
          const SizedBox(height: 14),
          _MemberBalanceCard(
            title: 'Who you owe',
            amount: detail.currentUserBalance < 0
                ? detail.currentUserBalance.abs()
                : 0,
            currencyCode: detail.group.currencyCode,
            members: owedMembers,
            positive: false,
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Suggested payments',
                  style: theme.textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () => context.pushNamed(
                  'settlement-history',
                  pathParameters: {'groupId': widget.groupId},
                ),
                child: const Text('History'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (settlementSuggestions.isEmpty)
            const Card(
              child: ListTile(
                leading: Icon(Icons.check_circle_outline),
                title: Text('No payments needed'),
                subtitle: Text('Everyone is settled up.'),
              ),
            )
          else
            ...settlementSuggestions.map((suggestion) {
              final payer = membersById[suggestion.payerId];
              final receiver = membersById[suggestion.receiverId];
              if (payer == null || receiver == null) {
                return const SizedBox.shrink();
              }
              final canRecord =
                  suggestion.payerId == detail.currentUserId ||
                  canRecordForOthers;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SuggestedPaymentCard(
                  payerName: payer.profile.id == detail.currentUserId
                      ? 'You'
                      : payer.profile.fullName ?? payer.profile.username,
                  receiverName: receiver.profile.id == detail.currentUserId
                      ? 'you'
                      : receiver.profile.fullName ?? receiver.profile.username,
                  currencyCode: detail.group.currencyCode,
                  amount: suggestion.amount,
                  onRecord: canRecord
                      ? () => context.pushNamed(
                          'record-settlement',
                          pathParameters: {'groupId': widget.groupId},
                          queryParameters: {
                            'payerId': suggestion.payerId,
                            'receiverId': suggestion.receiverId,
                            'amount': suggestion.amount.toStringAsFixed(2),
                          },
                        )
                      : null,
                ),
              );
            }),
          if (categories.isNotEmpty) ...[
            const SizedBox(height: 20),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _selectedCategory == null,
                    onSelected: (_) => setState(() => _selectedCategory = null),
                  ),
                  const SizedBox(width: 8),
                  ...categories.map(
                    (category) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(_categoryLabel(category)),
                        selected: _selectedCategory == category,
                        onSelected: (_) =>
                            setState(() => _selectedCategory = category),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          Text('Recent Expenses', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          if (expenses.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.receipt_long_outlined, size: 42),
                    SizedBox(height: 10),
                    Text('No expenses in this group yet.'),
                  ],
                ),
              ),
            )
          else
            ...expenses.map(
              (expense) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ExpenseCard(groupId: widget.groupId, expense: expense),
              ),
            ),
        ],
      ),
    );
  }
}

class _MemberBalanceCard extends StatelessWidget {
  const _MemberBalanceCard({
    required this.title,
    required this.amount,
    required this.currencyCode,
    required this.members,
    required this.positive,
  });

  final String title;
  final double amount;
  final String currencyCode;
  final List<MemberBalanceModel> members;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = positive
        ? theme.colorScheme.primary
        : theme.colorScheme.error;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title.toUpperCase(),
              style: theme.textTheme.labelLarge?.copyWith(color: color),
            ),
            const SizedBox(height: 8),
            Text(
              '$currencyCode ${amount.toStringAsFixed(2)}',
              style: theme.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (members.isEmpty) ...[
              const SizedBox(height: 8),
              Text(
                positive ? 'Nobody owes you.' : "You're all clear!",
                style: theme.textTheme.bodyMedium,
              ),
            ] else ...[
              const Divider(height: 24),
              ...members.map(
                (balance) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      _MemberAvatar(
                        profile: balance.member.profile,
                        radius: 15,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          balance.member.profile.fullName ??
                              balance.member.profile.username,
                        ),
                      ),
                      Text(
                        '$currencyCode ${balance.amount.abs().toStringAsFixed(2)}',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SuggestedPaymentCard extends StatelessWidget {
  const _SuggestedPaymentCard({
    required this.payerName,
    required this.receiverName,
    required this.currencyCode,
    required this.amount,
    required this.onRecord,
  });

  final String payerName;
  final String receiverName;
  final String currencyCode;
  final double amount;
  final VoidCallback? onRecord;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.arrow_forward)),
        title: Text('$payerName pays $receiverName'),
        subtitle: Text('$currencyCode ${amount.toStringAsFixed(2)}'),
        trailing: onRecord == null
            ? null
            : OutlinedButton(onPressed: onRecord, child: const Text('Record')),
      ),
    );
  }
}

class _ExpenseCard extends StatelessWidget {
  const _ExpenseCard({required this.groupId, required this.expense});

  final String groupId;
  final ExpenseSummaryModel expense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final net = expense.currentUserNet;
    final isLending = net > 0.005;

    return Card(
      child: ListTile(
        onTap: () => context.pushNamed(
          'expense-detail',
          pathParameters: {'groupId': groupId, 'expenseId': expense.id},
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.14),
          child: Icon(_expenseIcon(expense.category)),
        ),
        title: Text(expense.description),
        subtitle: Text(
          '${expense.paidByName} paid ${expense.currencyCode} ${expense.totalAmount.toStringAsFixed(2)}\n'
          '${expense.expenseDate.year}-${expense.expenseDate.month.toString().padLeft(2, '0')}-${expense.expenseDate.day.toString().padLeft(2, '0')}',
        ),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(isLending ? 'You lent' : 'Your share'),
            Text(
              '${isLending ? '+' : '-'}${expense.currencyCode} '
              '${(isLending ? net : expense.currentUserOwed).abs().toStringAsFixed(2)}',
              style: TextStyle(
                color: isLending
                    ? theme.colorScheme.primary
                    : theme.colorScheme.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberAvatar extends StatelessWidget {
  const _MemberAvatar({required this.profile, required this.radius});

  final ProfileModel profile;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final name = profile.fullName ?? profile.username;
    final initials = name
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

class _DetailError extends StatelessWidget {
  const _DetailError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('This group could not be loaded.'),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

String _balanceMessage(double amount) {
  if (amount > 0.005) return 'You are owed money in this group.';
  if (amount < -0.005) return 'You owe money in this group.';
  return 'You are settled up in this group.';
}

Color _balanceColor(BuildContext context, double amount) {
  final colors = Theme.of(context).colorScheme;
  if (amount > 0.005) return colors.primary;
  if (amount < -0.005) return colors.error;
  return colors.onSurfaceVariant;
}

String _categoryLabel(String category) {
  if (category.isEmpty) return 'Other';
  return '${category[0].toUpperCase()}${category.substring(1)}';
}

IconData _expenseIcon(String category) => switch (category.toLowerCase()) {
  'food' || 'restaurant' => Icons.restaurant,
  'transport' => Icons.local_taxi_outlined,
  'groceries' => Icons.shopping_cart_outlined,
  'travel' => Icons.flight_takeoff,
  'accommodation' => Icons.bed_outlined,
  'entertainment' => Icons.movie_outlined,
  'utilities' => Icons.bolt_outlined,
  _ => Icons.receipt_long_outlined,
};
