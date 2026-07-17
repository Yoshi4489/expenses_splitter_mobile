import 'package:expenses_splitter/features/auth/data/profile_model.dart';
import 'package:expenses_splitter/features/groups/data/group_detail_model.dart';
import 'package:expenses_splitter/features/groups/data/group_model.dart';
import 'package:expenses_splitter/features/groups/data/group_repository.dart';
import 'package:expenses_splitter/features/groups/domain/balance_calculator.dart';
import 'package:expenses_splitter/features/groups/screens/my_groups_screen.dart';
import 'package:expenses_splitter/features/groups/screens/group_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeReadGroupRepository implements GroupRepository {
  FakeReadGroupRepository(this.groups, {this.detail});

  final List<GroupSummaryModel> groups;
  final GroupDetailModel? detail;

  @override
  Future<List<GroupSummaryModel>> listGroups() async => groups;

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

  @override
  Future<GroupDetailModel> getGroupDetail(String groupId) async => detail!;
}

GroupModel testGroup() => GroupModel(
  id: 'group-1',
  name: 'Bali Trip',
  category: GroupCategory.trip,
  currencyCode: 'USD',
  simplifyDebts: true,
  createdBy: 'user-a',
  createdAt: DateTime.utc(2026, 7, 13),
  updatedAt: DateTime.utc(2026, 7, 13),
);

void main() {
  test('completed settlements reduce both members outstanding balances', () {
    final balances = calculateGroupBalances(
      splits: const [
        BalanceSplit(
          groupId: 'group-1',
          userId: 'user-a',
          paidAmount: 100,
          owedAmount: 40,
        ),
        BalanceSplit(
          groupId: 'group-1',
          userId: 'user-b',
          paidAmount: 0,
          owedAmount: 60,
        ),
      ],
      settlements: const [
        BalanceSettlement(
          groupId: 'group-1',
          payerId: 'user-b',
          receiverId: 'user-a',
          amount: 20,
        ),
      ],
    );

    expect(balances['group-1']!['user-a'], 40);
    expect(balances['group-1']!['user-b'], -40);
  });

  testWidgets('group list displays group membership and current balance', (
    tester,
  ) async {
    final repository = FakeReadGroupRepository([
      GroupSummaryModel(
        group: testGroup(),
        memberCount: 3,
        currentUserBalance: 42.5,
      ),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [groupRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: MyGroupsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bali Trip'), findsOneWidget);
    expect(find.text('3 members'), findsOneWidget);
    expect(find.text('You are owed'), findsOneWidget);
    expect(find.text('USD 42.50'), findsOneWidget);
  });

  testWidgets('group detail keeps primary navigation available', (
    tester,
  ) async {
    final now = DateTime.utc(2026, 7, 13);
    final profile = ProfileModel(
      id: 'user-a',
      username: 'alice',
      fullName: 'Alice',
      role: 'user',
      createdAt: now,
      updatedAt: now,
    );
    final member = GroupMemberModel(
      profile: profile,
      role: 'owner',
      joinedAt: now,
    );
    final repository = FakeReadGroupRepository(
      const [],
      detail: GroupDetailModel(
        group: testGroup(),
        currentUserId: profile.id,
        members: [member],
        memberBalances: [MemberBalanceModel(member: member, amount: 0)],
        expenses: const [],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [groupRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: GroupDetailScreen(groupId: 'group-1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Group settings'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Groups'), findsOneWidget);
    expect(find.text('Invites'), findsOneWidget);
    expect(find.text('Account'), findsOneWidget);
  });
}
