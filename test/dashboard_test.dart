import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/dashboard/application/dashboard_summary_provider.dart';
import 'package:expenses_splitter/features/dashboard/data/dashboard_summary_model.dart';
import 'package:expenses_splitter/features/dashboard/widgets/balance_summary_card.dart';
import 'package:expenses_splitter/features/groups/data/group_detail_model.dart';
import 'package:expenses_splitter/features/groups/data/group_model.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeDashboardGroupRepository implements GroupRepository {
  FakeDashboardGroupRepository({
    required this.summaries,
    required this.details,
  });

  final List<GroupSummaryModel> summaries;
  final Map<String, GroupDetailModel> details;

  @override
  Future<List<GroupSummaryModel>> listGroups() async => summaries;

  @override
  Future<GroupDetailModel> getGroupDetail(String groupId) async {
    return details[groupId]!;
  }

  @override
  Future<List<ProfileModel>> listAvailableMembers() async => const [];

  @override
  Future<GroupModel> createGroup({
    required String name,
    required GroupCategory category,
    required String currencyCode,
    required bool simplifyDebts,
    required List<String> memberIds,
  }) {
    throw UnimplementedError();
  }
}

GroupModel dashboardGroup(String id, String name, String currency) {
  final date = DateTime.utc(2026, 7, 14);
  return GroupModel(
    id: id,
    name: name,
    category: GroupCategory.trip,
    currencyCode: currency,
    simplifyDebts: true,
    createdBy: 'user-a',
    createdAt: date,
    updatedAt: date,
  );
}

GroupDetailModel dashboardDetail(
  GroupModel group, {
  List<ExpenseSummaryModel> expenses = const [],
}) {
  return GroupDetailModel(
    group: group,
    currentUserId: 'user-a',
    members: const [],
    memberBalances: const [],
    expenses: expenses,
  );
}

void main() {
  test(
    'dashboard keeps totals separated by currency and sorts activity',
    () async {
      final usdOwed = dashboardGroup('usd-owed', 'Trip', 'USD');
      final usdOwe = dashboardGroup('usd-owe', 'Home', 'USD');
      final eurOwe = dashboardGroup('eur-owe', 'Paris', 'EUR');
      final repository = FakeDashboardGroupRepository(
        summaries: [
          GroupSummaryModel(
            group: usdOwed,
            memberCount: 3,
            currentUserBalance: 50,
          ),
          GroupSummaryModel(
            group: usdOwe,
            memberCount: 2,
            currentUserBalance: -20,
          ),
          GroupSummaryModel(
            group: eurOwe,
            memberCount: 2,
            currentUserBalance: -10,
          ),
        ],
        details: {
          usdOwed.id: dashboardDetail(
            usdOwed,
            expenses: [
              ExpenseSummaryModel(
                id: 'older',
                description: 'Lunch',
                totalAmount: 20,
                currencyCode: 'USD',
                category: 'food',
                expenseDate: DateTime.utc(2026, 7, 12),
                paidByName: 'Yoshi',
                currentUserPaid: 20,
                currentUserOwed: 10,
              ),
            ],
          ),
          usdOwe.id: dashboardDetail(
            usdOwe,
            expenses: [
              ExpenseSummaryModel(
                id: 'newer',
                description: 'Taxi',
                totalAmount: 30,
                currencyCode: 'USD',
                category: 'transport',
                expenseDate: DateTime.utc(2026, 7, 14),
                paidByName: 'Sam',
                currentUserPaid: 0,
                currentUserOwed: 15,
              ),
            ],
          ),
          eurOwe.id: dashboardDetail(eurOwe),
        },
      );
      final container = ProviderContainer(
        overrides: [groupRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);

      final summary = await container.read(dashboardSummaryProvider.future);
      final usd = summary.currencyBalances.firstWhere(
        (balance) => balance.currencyCode == 'USD',
      );
      final eur = summary.currencyBalances.firstWhere(
        (balance) => balance.currencyCode == 'EUR',
      );

      expect(usd.owedToUser, 50);
      expect(usd.owedByUser, 20);
      expect(eur.owedToUser, 0);
      expect(eur.owedByUser, 10);
      expect(summary.groupsOwingUser, hasLength(1));
      expect(summary.groupsUserOwes, hasLength(2));
      expect(summary.recentActivity.first.expense.id, 'newer');
    },
  );

  testWidgets('balance card renders live currency totals', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BalanceSummaryCard(
            balances: [
              CurrencyBalanceSummary(
                currencyCode: 'USD',
                owedToUser: 50,
                owedByUser: 20,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('USD 50.00'), findsOneWidget);
    expect(find.text('USD 20.00'), findsOneWidget);
    expect(find.text(r'$120.00'), findsNothing);
  });
}
